# FEATURE PRESERVATION MATRIX — Sport Energy

**Date d'audit :** 2025-07-14  
**Commit de référence :** `6405c5c32bdf64fdaeff864e8c182928f6cc9806`  
**Mode :** Lecture seule — aucun fichier modifié  
**Périmètre :** Features existantes et fonctionnelles (statut F ou F partiel confirmé par les drafts Phase 0)

---

## Légende

| Colonne | Description |
|---|---|
| **Feature** | Nom de la fonctionnalité |
| **Fichiers** | Fichiers Dart / TypeScript principaux |
| **Route** | Route enregistrée dans `main.dart` via `AppRoutes` |
| **Données** | Source de données principale |
| **Tests** | Tests couvrant cette feature dans `test/` |
| **Rôle** | Rôle(s) autorisé(s) |
| **Risque de régression** | Ce qui peut casser lors des prochaines phases |

---

## 1. Authentification

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Connexion utilisateur | `lib/pages/auth/login_page.dart`, `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart` | `/login` | SQLite `users` via `DatabaseHelper` ; BCrypt avec mise à niveau des anciennes empreintes SHA-256 au login | `test/providers/auth_provider_test.dart`, `test/services/password_hasher_test.dart` | Tous | Toute modification du schéma `users` ou de `auth_service.dart` casse la connexion. La migration vers Supabase Auth doit préserver le flux `Provider.of<AuthProvider>` |
| Inscription | `lib/pages/auth/register_page.dart`, `lib/services/auth_service.dart` | `/register` | SQLite `users` | `test/providers/auth_provider_test.dart` | Tous | Ajout d'une colonne obligatoire dans `users` sans valeur par défaut casse l'inscription |
| Navigation par rôle (home routing) | `lib/main.dart` (Consumer<AuthProvider>), `lib/utils/route_guard.dart` | `/home` | `AuthProvider.currentUser.role` | `test/utils/route_guard_test.dart` | Tous | Renommer un rôle (ex. `Superuser` → `Admin`) sans mettre à jour `route_guard.dart`, `auth_service.dart` ET `auth_provider.dart` simultanément — les 3 fichiers contiennent des chaînes de rôle indépendantes |

---

## 2. Dashboard Admin

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Dashboard admin (métriques, graphiques) | `lib/pages/admin/admin_dashboard_page.dart`, `lib/providers/admin_dashboard_provider.dart`, `lib/services/admin_service.dart` | `/admin/dashboard` (RouteGuard.admin) | SQLite + Supabase (`AdminService`, `WorkoutService`) | Couvert par `test/providers/` indirectement | Administrator, Superuser | Modifier `AdminService.getAllUsers()` ou changer la structure de réponse Supabase casse les graphiques. `_totalTeams` hardcodé à 4 — pas de risque de régression mais donnée fausse |
| Gestion utilisateurs | `lib/pages/admin/admin_user_management_page.dart`, `lib/services/admin_service.dart` | `/admin/users` | Supabase | Aucun test direct | Administrator, Superuser | Toute modification de la structure `User` model casse l'affichage. Pagination UI non branchée — charger tout en mémoire peut OOM sur grands datasets |
| Gestion rôles | `lib/pages/admin/admin_role_management_page.dart`, `lib/services/admin_service.dart` | `/admin/roles` | Supabase | Aucun test direct | Administrator, Superuser | Ajouter un nouveau rôle sans mettre à jour `RouteGuard` et `AppRoles` crée des routes non protégées |
| Gestion programmes (admin) | `lib/pages/admin/admin_program_management_page.dart`, `lib/services/workout_service.dart` | `/admin/programs` | SQLite (`WorkoutService.getAllWorkouts`) | `test/services/workout_service_test.dart` | Administrator, Superuser | Modifier `WorkoutService.getAllWorkouts` ou la table `workouts` casse la liste |
| Statut backend | `lib/pages/admin/admin_backend_status_page.dart`, `lib/services/sync_service.dart`, `lib/services/supabase_service.dart` | `/admin/backend-status` | Supabase + ConnectivityService | Couvert par `test/services/supabase_service_test.dart`, `test/services/connectivity_test.dart` | Administrator, Superuser | Modifier `SyncService.syncNow()` peut casser le bouton de synchronisation |

---

## 3. Coach

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Liste et gestion des programmes (coach) | `lib/pages/coach/coach_programs_page.dart`, `lib/providers/coach_program_provider.dart` | `/coach/programs` (RouteGuard.coach) | SQLite (`CoachProgramProvider`, `DatabaseHelper`) | `test/providers/coach_program_provider_test.dart` | Coach, Administrator, Superuser | Modifier `CoachProgramProvider` ou le schéma `training_programs` casse la liste. La duplication de programme dépend de la cohérence de l'ID UUID |
| Assignation de programme | `lib/pages/coach/assign_program_page.dart`, `lib/services/coach_service.dart`, `lib/providers/coach_team_provider.dart` | `/coach/assign_program` | SQLite (`CoachTeamProvider`, `CoachService`) | Aucun test direct | Coach, Administrator, Superuser | La FK `program_assignments.programId → workouts(id)` (au lieu de `training_programs`) peut causer des assignations silencieusement incorrectes si un programme est créé sans workout associé |
| Gestion équipe (athlètes du coach) | `lib/pages/coach/coach_team_page.dart`, `lib/providers/coach_team_provider.dart` | `/coach/team` | SQLite (`CoachTeamProvider.loadAthletes`) | Couvert indirectement par `coach_program_provider_test.dart` | Coach, Administrator, Superuser | Modifier `coach_athletes` table ou `CoachTeamProvider.loadAthletes` casse la liste d'athlètes |

---

## 4. Nutritionniste

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Dashboard nutritionniste | `lib/pages/nutritionist/nutritionist_dashboard_page.dart`, `lib/services/nutrition_service.dart` | `/nutritionist/dashboard` (RouteGuard.nutritionist) | SQLite (`NutritionService`, `DatabaseHelper`) | Aucun test direct | Nutritionniste, Administrator, Superuser | Modifier `NutritionService` ou la table `meals` casse les graphiques macros et IMC |
| Gestion des repas | `lib/pages/nutritionist/nutritionist_meals_page.dart`, `lib/services/nutrition_service.dart` | `/nutritionist/meals` | SQLite | Aucun test direct | Nutritionniste, Administrator, Superuser | CRUD sur `meals` — toute modification du modèle `Meal` impacte cette page |
| Assignation repas aux athlètes | `lib/pages/nutritionist/nutritionist_athletes_page.dart`, `lib/services/nutrition_service.dart` | `/nutritionist/athletes` | SQLite (`DatabaseHelper.getAllUsers`, `NutritionService`) | Aucun test direct | Nutritionniste, Administrator, Superuser | `meal_assignments.assignedAt` stocke un INTEGER epoch — incohérent avec le reste du schéma ; toute migration de ce type peut causer des bugs de tri |

---

## 5. Athlète — Dashboard et Profil

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Dashboard athlète (courbes, macros, programmes) | `lib/pages/athlete/athlete_home_dashboard_view.dart`, `lib/providers/athlete_dashboard_provider.dart` (si présent dans MultiProvider) | sous-vue de `/home` | SQLite (`DatabaseHelper.getBodyMeasurementsForUser`, `WorkoutService.getProgramsForAthlete`) | Couvert par `test/services/body_measurements_test.dart` | Athlete | `AthleteDashboardProvider` mécanisme d'instantiation non vérifié dans MultiProvider (P2-7) — un changement dans `main.dart` peut empêcher son initialisation |
| Profil athlète (IMC historique, courbe) | `lib/pages/profile/athlete_profile_page.dart`, `lib/services/database_helper.dart` | `/profile` (si athlète) | SQLite (`body_measurements`) | `test/services/body_measurements_test.dart`, `test/models/body_measurement_test.dart` | Athlete | Modifier la table `body_measurements` ou `DatabaseHelper.getBodyMeasurementsForUser` casse la courbe IMC historique |
| Signalement douleur | `lib/pages/athlete/pain_report_page.dart`, `lib/services/database_helper.dart` | `/athlete/pain-report` | SQLite (`DatabaseHelper.insertPainReport`) | Couvert par `test/services/feedback_persistence_test.dart` (1 test échoue actuellement — verrou DB environnemental) | Athlete | Modifier la table `pain_reports` casse la persistance. Le test échouant peut masquer de vraies régressions |
| Feedback RPE | `lib/pages/athlete/rpe_feedback_page.dart`, `lib/services/database_helper.dart` | `/athlete/rpe-feedback` | SQLite (`DatabaseHelper.insertRpeSession`) | Couvert par `test/services/feedback_persistence_test.dart` | Athlete | Idem — modifier `rpe_sessions` casse la persistance |
| Séance active | `lib/pages/athlete/active_session_page.dart` | `/athlete/active_session` | Workout passé en argument (`Workout` model) | `test/widgets/workout_ui_test.dart` | Athlete | La transmission des données de séance vers `workout_summary_page.dart` est actuellement cassée (P1-12). Toute refonte de la navigation entre ces deux pages doit préserver les données de séance |

---

## 6. Workout et Exercices

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Liste des workouts | `lib/pages/workout/workout_page.dart`, `lib/services/workout_service.dart` | `/workouts` | SQLite (`WorkoutService`) | `test/services/workout_service_test.dart` | Tous | Modifier `WorkoutService.getAllWorkouts()` ou la table `workouts` casse la liste |
| Détail workout | `lib/pages/workout/workout_detail_page.dart`, `lib/services/workout_service.dart` | `/workout/detail` | SQLite (`WorkoutService.getWorkoutById`) | `test/services/workout_service_test.dart` | Tous | Modifier `WorkoutService.getWorkoutById()` ou le modèle `Workout` casse cette page |
| Bibliothèque d'exercices | `lib/pages/workout/exercice_library_page.dart`, `lib/services/exercise_catalog_repository.dart` | `/exercice/library` | Catalogue JSON (`ExerciseCatalogRepository.loadExercises`) | `test/services/exercise_catalog_test.dart` | Tous | `assets/data/exercise_catalog.json` non déclaré dans `pubspec.yaml` (P1-13) — la bibliothèque ne charge rien en runtime. Déclarer l'asset dans `pubspec.yaml` sans tester peut provoquer un crash si le format JSON a changé |
| Détail exercice | `lib/pages/workout/exercice_detail_page.dart`, `lib/services/exercise_data_service.dart` | `/exercice/detail` | Catalogue (`ExerciseDataService.getExercises`) | Couvert par `test/widgets/workout_ui_test.dart` | Tous | `videoUrl = ''` pour 14 seeds (P1-9) — le lecteur vidéo affiche un placeholder. Peupler les URLs sans tester le `VideoPlayerWidget` peut introduire des crashs |
| Lecteur vidéo exercice | `lib/widgets/common/video_player_widget.dart` | (widget) | URL vidéo depuis exercice | `test/widgets/video_player_widget_test.dart` | Tous | Modifier `VideoPlayerWidget` sans faire tourner `video_player_widget_test.dart` |

---

## 7. Nutrition et Alimentation

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Page diet (hub) | `lib/pages/diet/diet_page.dart`, `lib/services/nutrition_service.dart` | `/diet` | SQLite (`NutritionService.getMealsForAthlete`) | Aucun test direct | Athlete | 7 tiles de navigation — modifier une route dans `AppRoutes` sans mettre à jour la tile casse la navigation |
| Calculateur calories (IA) | `lib/pages/ai/calories_calculator_page.dart`, `lib/services/ai_proxy_service.dart`, `lib/data/tunisian_dishes_data.dart` | `/athlete/calories-calculator` | `AiProxyService` → Groq (Supabase Edge) + catalogue `allDishes` | `test/widgets/calories_calculator_test.dart`, `test/services/ai_proxy_test.dart` | Athlete | Modifier `AiProxyService.calculateCalories()` ou changer la signature JSON de retour des Edge Functions casse le calculateur. La liste `allDishes` hardcodée : remplacer par un lookup DB sans faire tourner `calories_calculator_test.dart` |
| Ask Me Gym (IA) | `lib/pages/ai/ask_me_gym_page.dart`, `lib/services/ai_proxy_service.dart` | `/athlete/ask-me-gym` | `AiProxyService.askGymQuestion` → Edge Function | `test/services/ai_proxy_test.dart` | Athlete | Modifier la signature de la Edge Function `ai-ask` casse les garde-fous santé |
| Base plats tunisiens | `lib/data/tunisian_dishes_data.dart` | (données) | Statique Dart | `test/data/tunisian_dishes_test.dart` | Tous | Modifier la structure de `TunisianDish` sans mettre à jour `tunisian_dishes_test.dart` et `calories_calculator_page.dart` |

---

## 8. Progrès et Analytics

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Graphiques de progression (poids, IMC, RPE, heatmap) | `lib/pages/progress/progress_charts_page.dart`, `lib/widgets/charts/sport_bi_charts.dart` | `/progress-charts` et `/performance/statistiques` | SQLite (`DatabaseHelper` : `body_measurements`, `rpe_sessions`, `pain_reports`) | `test/widgets/bi_charts_test.dart` | Tous | Modifier `DatabaseHelper.getBodyMeasurementsForUser()`, `.getRpeSessionsForUser()`, ou `.getPainReportsForUser()` casse les courbes. Deux routes pointent sur la même page — supprimer l'une sans vérifier les deux dans `AppRoutes` crée une route morte |
| Métriques corporelles | `lib/pages/progress/body_metrics_page.dart`, `lib/services/database_helper.dart` | `/body-metrics` | SQLite (`body_measurements`) | Couvert par `test/services/body_measurements_test.dart` | Tous | Modifier la table `body_measurements` ou `getBodyMeasurementsForUser` casse cette page |
| Bibliothèque de charts BI | `lib/widgets/charts/sport_bi_charts.dart` | (widget) | Données passées en paramètre | `test/widgets/bi_charts_test.dart` | Tous | `sport_bi_charts.dart` est consommé par 6+ pages — toute modification de l'API publique des widgets doit être propagée |

---

## 9. Social (fonctionnel minimal)

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Hub social | `lib/pages/social/social_navigation_page.dart` (si présent) | `/social` ou `/teams` | Mixte (hardcodé + SQLite) | Aucun test direct | Tous | La navigation sociale est entièrement hardcodée — risque minimal de régression technique, mais toute refonte vers des données réelles doit préserver les routes existantes |

---

## 10. Composants partagés (design system)

| Feature | Fichiers | Route | Données | Tests | Rôle | Risque de régression |
|---|---|---|---|---|---|---|
| Thème Athletic Dark | `lib/theme/sport_energy_theme.dart`, `lib/theme/sport_energy_colors.dart`, `lib/theme/sport_energy_tokens.dart`, `lib/theme/sport_energy_text_styles.dart` | (global) | Statique | `test/theme/sport_energy_design_system_test.dart` | Tous | Modifier les tokens de couleur ou de typographie impacte toutes les pages. Renommer une constante sans grep exhaustif casse la compilation |
| Visionneuse 3D | `lib/widgets/common/model_3d_viewer.dart` | (widget) | Fichier GLTF / URL | `test/widgets/model_3d_viewer_test.dart` | Tous | Modifier `model_3d_viewer.dart` (notamment la gestion `dispose` GPU) peut provoquer des memory leaks. Le fallback image statique (`_hasError`) doit être préservé |
| `Sport3DShowcaseStage` / `Sport3DPosterCarousel` | `lib/widgets/common/sport_3d_showcase_stage.dart`, `lib/widgets/common/sport_3d_poster_carousel.dart` | (widgets) | Statique (CustomPainter) | `test/widgets/ultimate_3d_ui_test.dart` | Tous | Rendu Flutter CustomPainter (haltères animés, anneau orbital) — aucune dépendance externe. Modifier les paramètres d'animation peut casser `ultimate_3d_ui_test.dart` |
| RouteGuard | `lib/utils/route_guard.dart` | (wrapper) | `AuthProvider` | `test/utils/route_guard_test.dart` | Tous | Toute modification de `RouteGuard.decide()` ou des noms de rôles autorisés doit faire tourner `route_guard_test.dart`. L'état `accessDenied` sans CTA login est un gap UX documenté — corriger sans casser la logique `redirectLogin` |
| Hors ligne (file IA) | `lib/services/offline_queue_service.dart`, `lib/services/connectivity_service.dart` | (services) | `sport_energy_queue.db` v1 | `test/services/offline_queue_test.dart`, `test/services/connectivity_test.dart` | Tous | Modifier la structure de `offline_queue` ou `OfflineQueueService` casse la file hors ligne IA. La DB séparée (`sport_energy_queue.db`) doit rester séparée de `sport_energy.db` |
| Synchronisation Supabase | `lib/services/session_sync_repository.dart`, `lib/services/sync_service.dart` | (services) | Supabase (`completed_sessions`) | `test/services/session_sync_test.dart` | Tous | `completed_sessions` n'a pas de fallback offline — modifier `SessionSyncRepository` sans ajouter de file locale peut perdre des données de séance silencieusement |
| Analyse de pose (heuristique) | `lib/services/pose_analysis.dart` | (service) | Local (angles caméra) | `test/services/pose_analysis_test.dart` | Athlete | L'heuristique d'angles actuelle est le seul mécanisme fonctionnel. Remplacer par ML Kit sans préserver le mode fallback heuristique casse `pose_analysis_test.dart` |

---

## 11. Tests — État de couverture par feature

| Groupe | Fichiers de test | Features couvertes | Résultat actuel |
|---|---|---|---|
| Services DB | `body_measurements_test.dart`, `feedback_persistence_test.dart`, `workout_service_test.dart`, `database_migrations_test.dart` | CRUD body_measurements, pain_reports, rpe_sessions, workouts | 85 passés / 1 échoué (verrou DB) |
| Services IA | `ai_proxy_test.dart`, `groq_service_test.dart`, `offline_queue_test.dart`, `supabase_service_test.dart` | AiProxyService, GroqService fallback, file hors ligne, Supabase init | ✅ |
| Services CV | `pose_analysis_test.dart`, `camera_height_calculator_test.dart` | Heuristique pose, calibration taille | ✅ |
| Services synchronisation | `session_sync_test.dart` | SessionSyncRepository | ✅ |
| Providers | `auth_provider_test.dart`, `coach_program_provider_test.dart` | Auth, Coach programs | ✅ |
| Modèles | `body_measurement_test.dart`, `dish_test.dart`, `imc_test.dart`, `meal_analysis_test.dart`, `subscription_test.dart`, `utilisateur_test.dart` | Validation modèles | ✅ |
| Widgets | `bi_charts_test.dart`, `calories_calculator_test.dart`, `model_3d_viewer_test.dart`, `pose_analysis_page_test.dart`, `ultimate_3d_ui_test.dart`, `video_player_widget_test.dart`, `workout_ui_test.dart`, `meal_photo_analysis_test.dart`, `anatomy_3d_test.dart`, `camera_height_estimator_test.dart` | Charts, calculateur, 3D, CV, vidéo | ✅ |
| Routes | `route_guard_test.dart`, `campaign_routes_test.dart` | RouteGuard, routes campagne | ✅ |
| Thème | `sport_energy_design_system_test.dart` | Tokens, rendu thème | ✅ |
| Données | `tunisian_dishes_test.dart` | Catalogue plats tunisiens | ✅ |
| Utils | `validation_test.dart` | Validation inputs | ✅ |

**Features sans test direct :** `admin_user_management_page`, `admin_role_management_page`, `nutritionist_*`, `diet_page`, `social/*`, `subscription_page`, `coach_team_page`.
