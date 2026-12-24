# FEATURE_STATUS_MATRIX — Sport Energy (Phase 0)

**Date :** 2026-12-24 — **Mode :** lecture seule — **Commit :** `e89ba8e` (branche `phase/complete-remaining-work`)
**Légende statut :** `working` (fonctionne, vérifié) · `partial` (implémenté mais incomplet/non validé) · `demo` (simulation explicite) · `broken` (ne fonctionne pas) · `missing` (absent) · `orphaned` (code présent mais plus routé/appelé) · `not_verified` (code présent, non testé sur appareil)
**Preuve :** « tel. » = vérifié sur téléphone Android réel (Infinix HOT 20) les 2026-12-23/24 ; « code » = inspection statique ; « test » = test automatisé ; « smoke » = smoke test API 32/32 du 2026-12-23 (non rejoué en Phase 0).

---

## 1. Authentification et accès

| Fonctionnalité | Rôle | Fichiers | Route / endpoint | Source données | État | Preuve | Tests | Risque régression | Prochaine action |
|---|---|---|---|---|---|---|---|---|---|
| Connexion | Tous | `lib/pages/auth/login_page.dart`, `auth_provider.dart`, `auth_service.dart`, `server/src/routes.js` `/auth/login` | `/login`, `POST /api/auth/login` | SQLite `users` + MongoDB `users` (JWT) | working | tel. (athlète, coach, admin, nutritionniste, docteur) | `auth_provider_test`, `password_hasher_test`, smoke | Schéma users / contrat API | — |
| Inscription | Tous | `register_page.dart`, `auth_service.dart` | `/register`, `POST /api/auth/register` | SQLite + MongoDB | working | smoke | `auth_provider_test` | Validation serveur | — |
| Déconnexion | Tous | `auth_provider.dart`, `mongo_api_service.dart` | — | JWT en mémoire | working | code/tel. | — | — | — |
| Navigation par rôle + garde de routes | Tous | `lib/main.dart`, `lib/utils/route_guard.dart`, `lib/constants/app_roles.dart` | toutes | `AuthProvider.user.role` | working | tel. (changement de rôles) | `route_guard_test` | Rôles normalisés des deux côtés | — |
| Mot de passe oublié / reset | Tous | `forgot_password_page.dart`, `password_reset_page.dart`, `routes.js` | `/forgot-password`, `/reset-password`, `POST /api/auth/forgot-password`, `/reset-password` | Mongo `password_resets` | partial | code : aucun envoi e-mail ; jeton imprimé en console si `NODE_ENV !== production` | smoke (partiel) | Fuite de jeton dans les logs | Intégrer SMTP ou flow sécurisé |
| Changement de mot de passe | Tous | `routes.js` `/auth/update-password` + écran profil | profil | Mongo `users` | working | code/smoke | — | — | — |
| Persistance de session | Tous | `mongo_api_service.dart` (`static String? _token`) | — | mémoire seulement | partial | code : jeton perdu au redémarrage, pas de secure storage | non | Perte de session / sécurité stockage | `flutter_secure_storage` |
| Vérification e-mail | — | — | — | — | missing | aucune trace | — | — | Phase sécurité |

## 2. Athlète — entraînement, progression, profil

| Fonctionnalité | Fichiers | Route | Source données | État | Preuve | Tests | Risque | Prochaine action |
|---|---|---|---|---|---|---|---|---|
| Tableau de bord athlète | `lib/pages/athlete/athlete_home_dashboard_view.dart`, `home_page.dart`, `athlete_dashboard_provider.dart` | `/home` | SQLite + Mongo | working | tel. | `workout_ui_test` (partiel) | Effort provider | — |
| Programmes / séances | `workout_page.dart`, `workout_detail_page.dart`, `seance_detail_page.dart`, `active_session_page.dart`, `workout_summary_page.dart`, `workout_service.dart` | `/workouts`, `/workout/detail`, `/seance/detail`, `/athlete/active_session`, `/athlete/workout_summary` | SQLite `workouts`, `exercises`, `completed_sessions_local` ; sync Mongo `sessions` | working | tel. (séance, minuteur, résumé) | `workout_service_test`, `session_sync_test`, `feedback_persistence_test` | Sync bidirectionnelle | Ajouter contrôle propriété serveur (IDOR) |
| Bibliothèque d'exercices (958) | `exercice_library_page.dart`, `exercise_catalog_repository.dart`, `assets/data/exercise_catalog.json`, `GET /api/exercises` | `/exercice/library` | Mongo `exercises` + asset local | working | tel. (recherche « marteau », « curls marteau ») | `exercise_catalog_repository_test`, `exercice_library_page_test` | Schéma catalogue | — |
| Fiche exercice (instructions, muscles, vidéo) | `workout/exercice_detail_page.dart`, `video_player_widget.dart` | `/exercice/detail` | Mongo/asset + `/media/videos` | working | tel. | `video_player_widget_test`, `workout_ui_test` | URLs vidéo | Ajouter sous-titres/explications écrites |
| Lecteur vidéo in-app | `lib/widgets/common/video_player_widget.dart` | — | `video_player` + Express `/media/videos` | working | tel. (lecture locale) | `video_player_widget_test` | Contrôleur non libéré | Vitesse 0.5x–2x, plein écran, retry à vérifier |
| Computer Vision pose (squat, curl) | `pose_analysis_page.dart`, `services/pose_analysis.dart`, `camera_pose_validation_service.dart`, `MainActivity.kt` | depuis fiche exercice (athlète) | caméra + ML Kit pose natif, stockage local `pose_sessions` | working (MVP) | tel. (caméra, permission, repères, repli manuel, 3 reps, résumé sauvegardé) | `pose_analysis_test`, `pose_analysis_page_test` | Seuils biomécaniques, appareils | Tester avec personne réelle, ajouter push-up/shoulder press (Phase 6) |
| Historique séances CV + sync | `pose_sessions` (SQLite v13), `meal_analyses` | — | SQLite | working | tel. (historique « Barbell Squat • 3 rép. ») | migrations test | — | Sync serveur autorisée (consentement) |
| Progression / graphiques | `progress_page.dart`, `progress_charts_page.dart`, `body_metrics_page.dart`, `widgets/charts/sport_bi_charts.dart` | `/progress`, `/progress-charts`, `/performance/statistiques`, `/body-metrics` | SQLite `body_measurements`, sessions | working | tel. (stats réelles) | `bi_charts_test`, `body_measurements_test`, `imc*` | Calculs IMC | Filtres période, limites IMC |
| Mesures corporelles + IMC | `body_measurement.dart`, `imc_card.dart`, `dashboard` | `/body-metrics`, `/progress` | SQLite | working | code/test | `imc_test`, `imc_bounds_test`, `body_measurement_test` | Seuils mineurs | Blocage seuils adultes < 18 ans |
| Estimation taille par caméra | `profile/camera_height_estimate_page.dart`, `camera_height_calibration.dart` | (depuis profil) | caméra | partial | code/test | `camera_height_calibration_test`, `camera_height_estimate_page_test` | Estimation expérimentale | Étiqueter « expérimental + intervalle » |
| Feedback RPE | `athlete/rpe_feedback_page.dart` | `/athlete/rpe-feedback` | SQLite `rpe_sessions` | working | code/test | `feedback_persistence_test` | — | — |
| Rapport de douleur | `athlete/pain_report_page.dart` | `/athlete/pain-report` | SQLite `pain_reports` | working | code/tel. (session précédente) | `feedback_persistence_test` | Non médical | — |
| Score de récupération | `athlete/recovery_score_page.dart` | `/athlete/recovery-score` | SQLite (RPE/douleur) | partial | code | — | Formule indicative | Documenter limites |
| Profil athlète | `profile/profile_page.dart`, `profile/athlete_profile_page.dart` | `/profile` | SQLite + Mongo | working | tel. | `utilisateur_test` | — | — |
| Mode Ramadan | `diet/ramadan_mode_page.dart` | `/ramadan-mode` | statique/UI | not_verified | code | non | Conseils sensibles | Revue contenu |
| Plan de repas | `diet/meal_plan_page.dart` | `/meal-plan` | SQLite `meals`, `meal_assignments` | working | code (corrigé session précédente) | — | — | Vérif. téléphone |
| Journal repas | `diet/meal_journal_page.dart` | `/diet/meal-journal` | SQLite/Mongo `meal_logs` | working | code | — | — | — |
| Suivi hydratation | `diet/water_tracker_page.dart` | `/water-tracker` | SQLite `water_tracking` + Mongo `/api/water` | working | tel. | — | IDOR serveur | Corriger endpoint |
| Conseils nutrition | `diet/nutrition_tips_page.dart` | `/nutrition-tips` | statique | partial | code | non | Contenu générique | Sourcer |
| Analyse photo repas | `diet/meal_photo_analysis_page.dart`, `meal_analysis_service.dart`, `routes.js` `/ai/meal-analysis` | `/diet/meal-photo-analysis` | caméra/galerie + Mongo CIQUAL + OpenRouter vision | partial | tel. (flux manuel sourcé CIQUAL : fourchette 232,5–387,5 kcal, enregistrement local) ; vision cloud bloquée HTTP 402 | `meal_analysis_test`, `meal_photo_analysis_page_test` | Crédits OpenRouter | Activer crédits ou garder flux manuel |
| Code-barres | `diet/barcode_scan_page.dart`, `GET /api/nutrition/barcode/:barcode` | `/diet/barcode-scan` | Open Food Facts (API externe) | partial | code | smoke | Complétude/qualité OFF | Vérifier produit + date |
| Calcul calories plats (IA sourcée) | `ai/calories_calculator_page.dart` / `diet/calories_page.dart`, `ai_proxy_service.dart`, `ai.js` `calculateCalories` | `/calories`, `/athlete/calories-calculator` | Mongo CIQUAL/curated | working | tel. (« Ouvrir le calcul sourcé ») | `ai_proxy_test`, `calories_calculator_page_test` | — | — |
| Ask Me Gym (IA) | `ai/ask_me_gym_page.dart`, `ai_proxy_service.dart`, `server/src/ai.js` `askGym` | `/athlete/ask-me-gym` | Mongo (exercices/foods/feature_content) + OpenRouter | partial | tel. (fallback local sourcé) ; OpenRouter 402 | smoke (model=local-rag-fallback), tests | Coût/quota/abus | Quotas par utilisateur, crédits |

## 3. Coach

| Fonctionnalité | Fichiers | Route / endpoint | Source | État | Preuve | Tests | Risque | Prochaine action |
|---|---|---|---|---|---|---|---|---|
| Liste / édition programmes (workouts) | `coach/coach_programs_page.dart`, `widgets/add_edit_workout_dialog.dart`, `workout_service.dart` | `/workouts`, `/coach/programs` | SQLite `workouts`, `exercises` ; Mongo exercices (picker) | working | tel. (création « Test Coach » + exercice « Ab Roller » depuis bibliothèque) | `workout_service_test`, `workout_ui_test` | — | — |
| Sélecteur bibliothèque exercices | `_ExerciseCatalogPickerSheet` dans `add_edit_workout_dialog.dart` | bottom sheet | Mongo `/api/exercises` | working | tel. | — | — | — |
| Création de programme (page dédiée) | `coach/create_program_page.dart`, `coach_program_provider.dart` | `/coach/create_program` | SQLite `training_programs` | partial | code : 2 TODO visibles (`Select exercises from library (TODO implement)`, `Schedule exercises (TODO)`), doublon avec le dialog | `coach_program_provider_test` | Confusion deux flux de création | Compléter ou retirer du routage |
| Assignation programme aux athlètes | `coach/assign_program_dialog.dart`, `assign_program_page.dart`, `coach_service.dart` | `/coach/assign_program` / dialog | SQLite `program_assignments` + Mongo directory | working | code/tel. (session précédente) | — | — | Ajouter contrôle rôle serveur |
| Équipe coach | `coach/coach_team_page.dart`, `coach_team_provider.dart` | `/coach/team` | SQLite `coach_athletes` + Mongo `users/directory` | working | code | — | — | — |
| Dashboard coach BI | `home_page.dart` (hub coach) + `sport_bi_charts.dart` | `/home` | SQLite/Mongo | working | tel. (session précédente) | `bi_charts_test` | — | — |

## 4. Nutritionniste

| Fonctionnalité | Fichiers | Route / endpoint | Source | État | Preuve | Tests | Risque | Prochaine action |
|---|---|---|---|---|---|---|---|---|
| Dashboard BI nutritionniste | `nutritionist/nutritionist_dashboard_page.dart`, `sport_bi_charts.dart` | `/nutritionist/dashboard` (guard) | Mongo meals / SQLite | working | tel. (session précédente) | `bi_charts_test` | — | — |
| Création / assignation plats | `nutritionist/nutritionist_meals_page.dart`, `diet` services, `routes.js` `/foods`, `/meals` | `/nutritionist/meals`, `/diet` | Mongo `foods` (CIQUAL + curatés), SQLite `meals` | working | tel. (session précédente) | — | IDOR `/api/meals` | Corriger ownership |
| Liste athlètes suivis | `nutritionist/nutritionist_athletes_page.dart`, `user_directory_repository.dart` | `/nutritionist/athletes` | Mongo `/users/directory` | working | code/tel. | — | — | — |

## 5. Docteur / santé

| Fonctionnalité | Fichiers | Route | Source | État | Preuve | Tests | Risque | Prochaine action |
|---|---|---|---|---|---|---|---|---|
| Dashboard BI docteur | `doctor/doctor_dashboard_page.dart` | `/doctor/dashboard` (guard) | SQLite rapports douleur/RPE | working | tel. (session précédente) | `bi_charts_test` | Données santé sensibles | Consentement/partage explicite (Phase 11) |
| Rôle Doctor / Physiotherapist | `app_roles.dart`, `route_guard.dart`, `routes.js` `ASSIGNABLE_ROLES` | — | — | working (rôle) | code/tel. | `route_guard_test` | Vérification qualifications absente | Phase 11 |

## 6. Administrateur

| Fonctionnalité | Fichiers | Route / endpoint | Source | État | Preuve | Tests | Risque | Prochaine action |
|---|---|---|---|---|---|---|---|---|
| Dashboard admin BI | `admin/admin_dashboard_page.dart`, `admin_dashboard_provider.dart`, `admin_service.dart` | `/admin/dashboard` | Mongo users + SQLite | working | tel. | smoke, tests | `_totalTeams`/KPI à vérifier réels | Audit formules KPI (Phase 10) |
| Gestion utilisateurs | `admin/admin_user_management_page.dart`, `routes.js /users` CRUD | `/admin/users` | Mongo users | working | tel. + smoke | smoke | Suppression irréversible | Audit log serveur |
| Gestion rôles | `admin/admin_role_management_page.dart`, `PATCH /users/:id/role` | `/admin/roles` | Mongo | working | tel./smoke | smoke | Escalade de privilèges | Journalisation |
| Gestion équipes | `admin/admin_team_management_page.dart`, SQLite `teams` | `/admin/teams` | SQLite | working | code | — | — | — |
| Gestion programmes | `admin/admin_program_management_page.dart` | `/admin/programs` | SQLite workouts | working | code | — | — | — |
| Journal d'audit | `admin/admin_audit_logs_page.dart`, `models/audit_log.dart` | `/admin/audit` | SQLite (local) | partial | code | — | Non serveur, non signé | Persister côté serveur |
| Réglages admin | `admin/admin_settings_page.dart` | `/admin/settings` | local | partial | code | — | — | — |
| Statut backend | `admin/admin_backend_status_page.dart`, `GET /api/health` | `/admin/backend-status` | Mongo health + ML summary | working | code (health OK) | — | — | — |

## 7. Social, 3D, abonnement

| Fonctionnalité | Fichiers | Route / endpoint | Source | État | Preuve | Tests | Risque | Prochaine action |
|---|---|---|---|---|---|---|---|---|
| Publications (feed, likes, commentaires, suppression) | `social/publications_page.dart`, `publication_service.dart`, `routes.js /publications` | `/publications`, `/api/publications` | Mongo `publications`, `publication_comments` | working | smoke/code (0 publication seedée) | — | Modération absente | Modération + signalement |
| Équipes (découverte, création, détail) | `social/teams_page.dart`, `create_team_page.dart`, `team_detail_page.dart`, SQLite `teams` | `/teams`, `/create-team`, `/team-detail` | SQLite | working | tel. (session précédente) | — | Local uniquement | Sync serveur |
| Coachs / nutritionnistes (annuaire, détail) | `social/coaches_page.dart`, `nutritionists_page.dart`, `coach_detail_page.dart`, `nutritionist_detail_page.dart`, `user_directory_repository.dart` | `/coaches`, `/nutritionists`, `*-detail` | Mongo `/users/directory` | working | tel. (session précédente) | — | — | — |
| Défis | `social/challenges_page.dart` | `/challenges` | statique/UI | not_verified | code | non | — | Vérifier |
| Chat social | `social/chat_page.dart` | `/chat` | local/UI | not_verified | code | non | — | Vérifier / cahier des charges IA chat séparé |
| Salon 3D / carrousel campagnes | `sport_3d_poster_carousel.dart`, `campaign_poster_repository.dart`, `/api/feature-content` | accueil | Mongo `feature_content` (1039) | working | tel. (4 campagnes, pas de débordement) | `sport_3d_poster_carousel_test`, `campaign_poster_repository_test`, `campaign_routes_test` | — | — |
| Anatomie 3D interactive | `sport_anatomy_3d_canvas.dart`, `athlete/muscle_map_page.dart` | `/athlete/muscle-map` | `data/processed/anatomy_muscles.json` (15 groupes) | partial | code : rendu 3D projeté procédural (pas GLB, pas de mesh nommé) | `anatomy_3d_test`, `ultimate_3d_ui_test` | Spec §5.1 exige GLB | Fournir GLB + fallback 2D |
| Model viewer GLB | `widgets/common/model_3d_viewer.dart` | — | `model_viewer_plus` | partial/orphaned | code : aucun `.glb` dans le dépôt | `model_3d_viewer_test` | Pas d'asset réel | Phase 5 |
| Three.js viewer | `sport_threejs_viewer.dart`, `sport_3d_showcase_stage.dart` | accueil | WebView Three.js (CDN ?) | partial | code | `ultimate_3d_ui_test` | Dépendance réseau/WebView | Vérifier offline |
| Abonnement Premium / paiement | `subscription_page.dart`, `subscription_provider.dart`, `payment_service.dart` | `/subscription` | local, simulé | demo | code : `[DEMO]` explicite | `subscription_test` | Aucun paiement réel | Phase 12 (sandbox puis prod) |

## 8. Capacités absentes (cahier des charges)

| Capacité (spec) | Statut | Commentaire |
|---|---|---|
| Backend Python FastAPI + PyMongo Async (§12.3, Phase 2) | **missing** | Seul Express/Mongo existe |
| Onboarding intelligent / objectifs / niveau athlète (§1.3–1.4, Phase 3) | **missing/partial** | Profil basique (taille/poids/âge/genre) ; pas d'objectifs ni niveau déclarés |
| Moteur de programme adaptatif par règles (§2, Phase 3) | **missing** | Programmes créés par coach ; pas de génération déterministe |
| Compétitions / athlètes pro (§10, Phase 11) | **missing** | — |
| Rendez-vous / planning professionnels (§9.1, Phase 11) | **missing** | — |
| Planning intelligent, états de séance, absence/replanification (§9.1–9.2, Phase 9) | **missing** | — |
| Notifications SSE, push FCM, SMTP, in-app inbox (§9.3, Phase 9) | **missing** | — |
| Orchestration n8n / webhooks (§9.4) | **missing** | — |
| Projections ML 6/12 mois + intervalles (§7, Phase 8) | **missing** | Seul le classifieur vidéo existe (research, 36 % acc.) |
| Consentements structurés, export/suppression (§14) | **missing/partial** | Consentement caméra/photo en UI (champ `consentRef` local) ; pas de collection `consents` |
| Quotas IA / cache / feedback utilisateur (§8.3) | **partial** | Rate limit 30 req/min/IP sur endpoints IA/nutrition ; pas de quota par utilisateur |
| KPI documentés (formule/source/limites) (§11.3) | **partial** | Graphiques BI présents ; pas de dictionnaire KPI |
| Freemium règles d'accès (§13.1) | **partial** | UI premium/guard existe, sans quotas serveur |
