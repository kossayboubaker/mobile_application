# Sport Energy — Audit Technique & Plan de Transformation Visuelle

**Date :** 2 décembre 2026  
**Référence :** `SPORT_ENERGY_VISUAL_TRANSFORMATION.md`  
**Cible :** Application Flutter existante (`projetmobile` — *Sport Energy*)

---

## 1. Versions SDK & Configuration Plateformes

- **Flutter** : `3.50.1` (`channel stable`)
- **Dart** : `3.14.0` (`environment: sdk: ^3.9.2` dans `pubspec.yaml`)
- **Android** (`android/app/build.gradle.kts`) : `namespace = "tn.esprit.projetmobile"`, `compileSdk = flutter.compileSdkVersion`, `minSdk = flutter.minSdkVersion`, `targetSdk = flutter.targetSdkVersion`, Java/Kotlin 17.
  - **Anomalie corrigée / identifiée** : `<uses-permission android:name="android.permission.INTERNET"/>` était absent de `android/app/src/main/AndroidManifest.xml` (présent uniquement dans `debug/AndroidManifest.xml`).
- **iOS** (`ios/Runner.xcodeproj/project.pbxproj`) : `IPHONEOS_DEPLOYMENT_TARGET = 13.0`.
- **UI Kit** : `material_ui: ^1.1.0` (importé dans tout `lib/` et `test/`).

---

## 2. État Baseline (Avant Transformation)

- **`dart analyze`** : `No issues found!`
- **`flutter test`** : `64/64` tests passés.
- **Images de référence (`design/reference/`)** : Dossier absent du dépôt à la date de l'audit ; transformation visuelle guidée par les spécifications `SPORT_ENERGY_VISUAL_TRANSFORMATION.md` (Section 2 — *Premium Athletic Dark* `#090B0A` / `#171C18` / `#B7FF35`).
- **Anomalie UI runtime constatée** : `ActiveSessionPage` (`lib/pages/athlete/active_session_page.dart:143-151`) présente un `RenderFlex overflowed by 35 pixels on the right` sur la ligne de badges `_SmallInfo` dans `ListTile.subtitle`.
- **Assets 3D** : Aucun dossier `assets/` ni modèle `.glb` anatomique segmenté présent dans le dépôt ; `MuscleMapPage` pointe actuellement sur `https://modelviewer.dev/shared-assets/models/Astronaut.glb` via `model_viewer_plus: ^1.9.0`.

---

## 3. Cartographie de l'Architecture & Persistance

### Couches principales (`lib/`)
- `routes/app_routes.dart` + `main.dart` : `MultiProvider` (`AuthProvider`, `SubscriptionProvider`, `AdminDashboardProvider`, `CoachTeamProvider`, `CoachProgramProvider`, `ConnectivityService`) et navigation par rôle dans `MainNavigation`.
- `models/` : `utilisateur.dart`, `workout.dart`, `exercise.dart`, `training_program.dart`, `meal.dart`, `diet.dart`, `audit_log.dart`, `subscription.dart`.
- `services/` :
  - `database_helper.dart` (SQLite v5 : `users`, `coach_athletes`, `training_programs`, `coach_notes`, `program_assignments`, `meals`, `meal_assignments`).
  - `workout_database_helper.dart` (SQLite v2 : `workouts`, `exercises`).
  - `auth_service.dart` (BCrypt + JWT local via `dart_jsonwebtoken`).
  - `ai_proxy_service.dart` + `groq_service.dart` (Supabase Edge Functions `ai-calories` / `ai-ask` avec fallback OpenRouter/Groq via `--dart-define`).
  - `offline_queue_service.dart`, `sync_service.dart`, `session_sync_repository.dart`, `connectivity_service.dart`.
  - `workout_service.dart`, `coach_service.dart`, `admin_service.dart`, `nutrition_service.dart`, `pdf_service.dart`, `payment_service.dart`, `exercise_data.dart`.
- `data/` : `dishes_data.dart`, `tunisian_dishes_data.dart`.

### Inventaire des Écrans (54 pages)
- **Auth** : `LoginPage`, `RegisterPage`, `ForgotPasswordPage`.
- **Accueil / Dashboard** : `HomePage`, `AthleteHomeDashboardView`.
- **Entraînements & Exercices** : `WorkoutPage`, `WorkoutDetailPage`, `SeanceDetailPage`, `ExerciceLibraryPage`, `ExerciceDetailPage`, `ActiveSessionPage`, `WorkoutSummaryPage`, `RpeFeedbackPage`, `PainReportPage`, `RecoveryScorePage`.
- **IA & Outils** : `CaloriesCalculatorPage`, `AskMeGymPage`, `MuscleMapPage`.
- **Nutrition** : `DietPage`, `MealPlanPage`, `NutritionTipsPage`, `WaterTrackerPage`, `CaloriesPage`, `MealJournalPage`, `BarcodeScanPage`, `RamadanModePage`.
- **Progression & Profil** : `ProgressPage`, `ProgressChartsPage`, `BodyMetricsPage`, `AthleteProfilePage`, `ProfilePage`, `SubscriptionPage`.
- **Coach** : `CoachProgramsPage`, `CreateProgramPage`, `AssignProgramPage`, `CoachTeamPage`.
- **Nutritionniste** : `NutritionistDashboardPage`, `NutritionistMealsPage`, `NutritionistAthletesPage`.
- **Admin** : `AdminDashboardPage`, `AdminUserManagementPage`, `AdminRoleManagementPage`, `AdminTeamManagementPage`, `AdminAuditLogsPage`, `AdminSettingsPage`, `AdminBackendStatusPage`, `AdminProgramManagementPage`.
- **Social** : `SocialNavigationPage`, `TeamsPage`, `TeamDetailPage`, `CreateTeamPage`, `ChatPage`, `ChallengesPage`, `CoachesPage`, `CoachDetailPage`, `NutritionistsPage`, `NutritionistDetailPage`.

---

## 4. Points de Vigilance Sécurité & Risques

1. **Clés API IA (`GroqService`)** : Pas de clé hardcodée dans `lib/*.dart`, mais en mode fallback sans Supabase, `run_app.ps1` injecte `OPENROUTER_API_KEY` via `--dart-define` côté client (extractible d'un APK). En production, utiliser exclusivement les Edge Functions Supabase (`AiProxyService`). Une clé Groq figurant dans l'historique git initial (`9eb816e`) doit être révoquée si ce n'est déjà fait.
2. **`JWT_SECRET` (`AuthService`)** : Fallback `'dev-secret-change-in-production'` côté client ; ne pas utiliser en production.
3. **Permission `INTERNET`** : Absente de `android/app/src/main/AndroidManifest.xml` (requise pour les builds release).
4. **IMC** : Actuellement persisté comme instantané (`height`, `weight`, `age`, `gender`) sur la table `users`, sans table d'historique daté distincte. `BodyMetricsPage` et `ProgressChartsPage` affichent des données d'exemple signalées par bandeau.

---

## 5. Évaluation de la Technologie 3D

| Candidat | Moteur | Sélection individuelle de muscle & highlight | Compatibilité | Décision |
|---|---|---|---|---|
| **`interactive_3d`** | Google Filament (Android) + SceneKit (iOS) | Oui, sélection de nœuds nommés + surbrillance | Flutter `3.50.1` ≥ `3.44.0`, iOS `13.0` | **Option prioritaire** dès réception d'un `.glb` anatomique multi-meshes |
| `flutter_3d_controller` | Viewer GLB/OBJ | Pas de hit-test/recoloration native par nœud anatomique | OK | Non retenu |
| `model_viewer_plus` (`^1.9.0`, installé) | WebView `<model-viewer>` | Pas de sélection de muscle sans bridge JS lourd | OK (WebView) | Conservé en attente du `.glb` segmenté |
| Three.js WebView | WebGL (`THREE.Raycaster`) | Contrôle complet par mesh nommé | WebView requis | **Plan B** si `interactive_3d` échoue lors du POC |

**Pré-requis** : Un fichier `.glb` anatomique multi-meshes sous licence commerciale/redistribution valide (vérifié dans Blender + Khronos glTF Validator) reste indispensable pour activer la sélection individuelle d'un muscle sur le modèle 3D.

---

## 6. Checklist de Préservation Fonctionnelle

- [x] Conservation de toutes les routes (`AppRoutes` & `MainNavigation`) et des contrôles de rôles (`AuthProvider`).
- [x] Conservation de la logique SQLite (`DatabaseHelper`, `WorkoutDatabaseHelper`), Supabase et file hors ligne (`OfflineQueueService`).
- [x] Conservation des formules et règles métier (calcul IMC, calculateur de calories `AiProxyService`/`GroqService`, Ask Me Gym, RPE/douleur/récupération).
- [x] Aucune donnée fictive ajoutée aux écrans connectés.
