# AUDIT_V2 — Audit technique complet — Sport Energy (Phase 0)

Workspace : `c:\Users\kossa\OneDrive\Desktop\mobile_application` — application Flutter **Sport Energy** (package `projetmobile`, SDK Dart `^3.9.2`, Flutter 3.50.1 / Dart 3.14.0 installé). Aucune modification de code source n'a été effectuée pour cet audit.

Sources : findings des quatre branches d'audit (architecture, écrans, commandes/sécurité/performance, gaps CDC v2) — `.agents/tasks/phase0audit/{arch,screens,commands,cdc}.md`.

---

## 1. Résumé exécutif

1. Le socle technique est sain : `flutter analyze` 0 problème, 66/66 tests passés, build APK debug réussi (232 MB) — mais SQLite local reste la source de vérité et l'auth Supabase n'est pas utilisée.
2. ~40 % des 58 écrans sont réellement fonctionnels ; 14 écrans factices non étiquetés (social, équipes, défis, meal plan) et 5 DEMO honnêtes.
3. Sécurité : aucune clé API dans le code commité (`.env` local non versionné), mais JWT secret par défaut faible, edge functions `--no-verify-jwt` + CORS `*`, et aucune garde de rôle sur les routes admin/coach/nutritionniste (P0).
4. Aucune base technique pour les phases 2-6 : pas de `video_player`, `camera`, ML/pose, `image_picker`, `fl_chart` ; vidéos example.com mortes, 3D = Astronaut de démo.
5. Priorités : (1) verrouiller sécurité/backend, (2) catalogue vidéo réel, (3) historique mesures + graphiques, (4) prototype CV squat/curl, puis 3D/anatomie et IA avancée.

---

## 2. Sorties des commandes (résultats bruts)

### flutter analyze
```
Analyzing mobile_application...
No issues found! (ran in 48.9s)
Exit Code: 0
```
**0 erreur, 0 warning, 0 info.**

### flutter test
```
00:21 +66: All tests passed!
Exit Code: 0
```
**66/66 tests passés, 0 échec.** Fichiers : tunisian_dishes, dish, imc_bounds, imc, subscription, utilisateur, auth_provider, coach_program_provider, ai_proxy, connectivity, groq (config), offline_queue, session_sync, supabase_service, workout_service, validation, model_3d_viewer, workout_ui.

Remarque : `test/utils/validation_test.dart` existe alors que `lib/utils/` n'existe pas — le test passe (le code de validation IMC est vraisemblablement résolu via un autre import) ; origine exacte de l'import : non déterminée, à clarifier.

### flutter build apk --debug
```
Build succeeded.
Sortie : build\app\outputs\flutter-apk\app-debug.apk
Taille : 231 881 683 octets (~232 MB, debug, non obfusqué)
```
Build de diagnostic **réussi**, aucune erreur de compilation. Un build release (obfuscation + tree-shaking) reste à produire avant toute mise en production.

---

## 3. Architecture actuelle

### 3.1 Dépendances (pubspec.yaml, 18 runtime + 3 dev)

| Package | Version | Rôle / Remarque |
|---|---|---|
| `provider` | ^6.1.5 (déclaré 6.0.5) | State management (MultiProvider dans main.dart) |
| `sqflite` / `sqflite_common_ffi` | ^2.3.0 / ^2.4.7 | SQLite mobile + desktop/tests |
| `path` / `path_provider` | ^1.8.3 / ^2.1.0 | Chemins DB & PDF |
| `http` | ^1.2.0 | Appels LLM directs (GroqService) — ⚠ clé côté client |
| `supabase_flutter` | ^2.8.4 | Backend (auth non utilisée, edge functions, sync) — config `--dart-define` |
| `connectivity_plus` | ^6.1.4 | Détection réseau (ConnectivityService) |
| `model_viewer_plus` | ^1.9.0 | Rendu 3D WebView (`<model-viewer>`) |
| `uuid` | ^4.5.1 | IDs |
| `bcrypt` | ^1.1.3 | Hash mots de passe (client) |
| `dart_jsonwebtoken` | ^2.11.0 | JWT local, secret `--dart-define JWT_SECRET` (défaut faible) |
| `pdf` / `share_plus` | ^3.10.0 / ^13.3.1 | Rapport PDF athlète + partage |
| `intl` / `url_launcher` | ^0.20.2 / ^6.1.11 | Dates, liens externes |
| `material_ui` | ^1.1.0 | ⚠ package non standard ; importé à la place de `flutter/material.dart` dans plusieurs fichiers — risque de build cassé s'il disparaît de pub |

Dev : `flutter_test`, `flutter_lints` ^5.0.0, `webview_flutter_platform_interface` ^2.15.1.

**Absents (bloquant pour les phases 2-6)** : `camera`, `video_player`, `tflite`/`mediapipe`/ML Kit, `image_picker`, `fl_chart`, `go_router`, `permission_handler`, `flutter_secure_storage`, `health`.

### 3.2 Structure du code

117 fichiers Dart dans `lib/`, 18 dans `test/`, 2 edge functions TypeScript dans `supabase/functions/`.

- `lib/main.dart` (559 lignes) : MultiProvider, table `routes:` (~55 entrées), MainNavigation (bottom nav par rôle), SocialNavigationPage.
- `lib/pages/` : 58 fichiers répartis en auth (3), home (1), workout (5), diet (8), progress (3), social (8), coach (5), admin (8), nutritionist (3), athlete (7), ai (2), profile (2), racine (2).
- `lib/models/` (8) : utilisateur, workout, exercise, training_program, meal, diet, subscription, audit_log.
- `lib/providers/` (6) : voir 3.3.
- `lib/services/` (18) : voir 3.4.
- `lib/theme/` (3) : colors, text_styles, theme (noir/anthracite/vert lime `0xFFB7FF35`).
- `lib/data/` (2) : plats (dishes_data, tunisian_dishes_data — 30+ plats tunisiens, valeurs estimées non sourcées).
- `lib/widgets/` : 10 + 7 sous-répertoires (dont `common/` : connectivity_banner, error_widget, loading_indicator, model_3d_viewer, premium_guard, sport_energy_ui, sport_image avec fallback placeholder).
- 23 fichiers `lib/` > 300 lignes ; les 4 plus gros : `admin_team_management_page` (709), `calories_page` (675), `athlete_home_dashboard_view` (672), `main.dart` (559).

### 3.3 Providers (6)

| Provider | État |
|---|---|
| `AuthProvider` | Réel (délègue à AuthService SQLite + JWT local). Auth Supabase initialisée mais non utilisée pour le login. |
| `SubscriptionProvider` | **Démo** — `loadSubscription` = `Future.delayed(200ms)` puis `Subscription.free()` (commentaire [DEMO]). |
| `AdminDashboardProvider` | Partiel — totalUsers réel ; `_totalTeams = 4` codé en dur. |
| `CoachTeamProvider` | Réel (SQLite coach_athletes). |
| `CoachProgramProvider` | Réel (SQLite training_programs). |
| `AthleteDashboardProvider` | Partiellement réel ; non enregistré dans le MultiProvider de main.dart — mécanisme d'instantiation exact : non déterminé, à vérifier. |

Plus `ConnectivityService` (ChangeNotifier) enregistré comme provider.

### 3.4 Services (18)

| Service | État |
|---|---|
| `AuthService` | Réel (local). ⚠ JWT secret par défaut `'dev-secret-change-in-production'` ; `motDePasse` hashé mais jamais effacé du model. |
| `DatabaseHelper` | Réel — `sport_energy.db` **v5**, migrations 1→5. |
| `WorkoutDatabaseHelper` | Réel — **même fichier DB déclaré v2** : conflit de version potentiel (sqflite rejette un downgrade). Risque d'intégrité n°1. |
| `WorkoutService` | Réel (seed 2 workouts, `videoUrl: ''`). |
| `NutritionService` | Réel (tables créées à la volée, seed minimal). |
| `CoachService` | Réel ; fallback `coachId = 'coach-default'` si non connecté. |
| `AdminService` | Partiel — users réels ; permissions par défaut en dur (stub). |
| `ConnectivityService` | Réel. |
| `OfflineQueueService` | Réel (SQLite `sport_energy_queue.db`). |
| `SyncService` | Partiel — rejoue la file mais **le résultat IA est perdu** (pas de stockage ni notification). |
| `GroqService` | Réel mais dangereux — clé LLM côté client (contradictoire avec l'edge function). |
| `SupabaseService` | Réel (dégradation propre si non configuré). |
| `AiProxyService` | Réel — routage calories/ask vers edge functions, fallback GroqService. |
| `SessionSyncRepository` | Réel — sync vers table Supabase `completed_sessions` (SQL documenté dans supabase/README.md, pas de migration versionnée). |
| `PDFService` | Réel — IMC calculé (formule correcte). |
| `PaymentService` | **Démo** — [DEMO] explicite, aucune transaction. |
| `ExerciseDataService` | Statique — catalogue en dur, `videoUrl` example.com (liens morts). |

Bilan : ~12 réels, 3 partiels, 2 démo/statiques, 1 à risque (GroqService).

### 3.5 Schéma SQLite

**`sport_energy.db` (DatabaseHelper, v13)** : `users` (idUtilisateur PK, nom, prenom, email UNIQUE, mot de passe BCrypt avec mise à niveau des anciennes empreintes SHA-256, role, createdAt, isActive, preferences, profileImage, bio, height, weight, age, gender), `coach_athletes`, `training_programs`, `coach_notes`, `program_assignments` et tables ajoutées par migrations. Aucune amorce administrateur n'est créée pour les nouvelles bases ; les comptes existants sont préservés.

**Conflit de version** : `WorkoutDatabaseHelper` ouvre le même fichier en **v2** (tables `workouts`, `exercises` avec FK CASCADE, seeds `videoUrl: ''`). Selon l'ordre d'init, échec `openDatabase` ou schéma divergent possible.

**`sport_energy_queue.db` (v1)** : `offline_queue` (id, type, payload, createdAt, status).

**Tables nutrition à la volée** : `meals`, `meal_assignments`.

**Schéma distant Supabase (documenté, non versionné)** : `completed_sessions` (RLS activée, policy `auth.uid() = athlete_id`).

### 3.6 Edge Functions Supabase

| Function | Rôle |
|---|---|
| `ai-calories` | Reçoit `{dishes: [{name, portionG}]}`, exige JSON strict (kcal, macros, total). Provider OpenRouter (`baidu/ernie-5.5-flash-preview:free`) ou Groq (`llama-3.3-70b-versatile`). |
| `ai-ask` | Q&A coach sportif avec garde-fous médicaux, max 300 mots, français. Même routage. |

Limites : **déployées `--no-verify-jwt`**, CORS `*`, pas de rate limiting, pas de cache réel (`cached: false` en dur), clés correctement dans les secrets Supabase.

### 3.7 Routes

Table `routes:` (~55 entrées) dans `main.dart` + constantes `AppRoutes`. Points relevés :
- `/progress` absent de la table `routes:` (navigation par `MaterialPageRoute` probable) — à confirmer.
- `AppRoutes.athletePrograms` (`/athlete/programs`) et `AppRoutes.programDetail` définies mais **aucun écran ni entrée routes**.
- Navigation par `MaterialPageRoute` direct dans plusieurs pages.
- `SocialNavigationPage` : widget orphelin, statistiques communautaires codées en dur (« 150+ membres », « 25 coachs »).

---

## 4. Matrice fonctionnalité/statut (58 écrans par rôle)

Légende : **F** = fonctionnel (données réelles, actions réelles), **P** = partiel, **S** = stub (factice non étiqueté), **D** = stub étiqueté DEMO. Données : R = réelles, H = hardcodées.

| Page | Rôle | Statut | Données |
|---|---|---|---|
| login_page | Tous | F | R |
| register_page | Tous | F | R |
| forgot_password_page | Tous | **S** | H (aucun service, snackbar factice) |
| home_page | Tous (routage par rôle) | F | R |
| athlete_home_dashboard_view | Athlète | F | R |
| active_session_page | Athlète | P | R (résumé = SnackBar, pas de vraies données transmises) |
| workout_summary_page | Athlète | D | H (banner « données d'exemple ») |
| muscle_map_page | Athlète | P | H (grille muscles + Astronaut.glb démo, étiqueté) |
| recovery_score_page | Athlète | D | H (score 72 codé, banner) |
| rpe_feedback_page | Athlète | P | locale (aucune persistance) |
| pain_report_page | Athlète | **S** | locale (aucun bouton d'envoi) |
| workout_page | Coach+Admin (guard) | F | R |
| workout_detail_page | Tous | F | R (états loading/error/empty gérés) |
| seance_detail_page | Tous | F | R |
| exercice_library_page | Athlète | F | R (catalogue embarqué) |
| exercice_detail_page | Athlète | P | H (videoUrl example.com mortes) |
| pages/exercise_detail_page.dart (racine) | — | S (simple `export`) | — |
| coach_programs_page | Coach | F | R |
| create_program_page | Coach | P | R mais 2 TODO (sélection exercices / planification) |
| assign_program_page + dialog | Coach | F | R (⚠ ListView non lazy) |
| coach_team_page | Coach | F | R |
| nutritionist_dashboard / meals / athletes | Nutritionniste | F | R (3 pages) |
| admin_dashboard / user_management / role_management / audit_logs / settings / program_management / backend_status | Admin | F | R (7 pages) |
| admin_team_management_page | Admin | **S** | H (4 équipes codées en dur) |
| profile_page | Coach/Admin/Nutritionniste | P | R + liens sociaux morts, partage stub |
| athlete_profile_page | Athlète | F | R |
| diet_page | Athlète | P | H (hub vers enfants factices) |
| meal_plan_page | Athlète | **S** | H (5 repas codés, FAB vide) |
| nutrition_tips_page | Athlète | P | H (lecture seule, acceptable) |
| water_tracker_page | Athlète | P | locale (non persisté) |
| calories_page | Athlète | P | locale (10 aliments codés, non persisté) |
| meal_journal_page | Athlète | D | H (banner DÉMO) |
| barcode_scan_page | Athlète | **S** | H (1 produit Nutella, pas de caméra) |
| ramadan_mode_page | Athlète | P | H (statique) |
| progress_page | Athlète | P | H (hub) |
| progress_charts_page | Athlète | D | H (banner, 2 séries codées) |
| body_metrics_page | Athlète | D | H (IMC 23.7 codé, banner) |
| teams_page / team_detail / create_team | Athlète | **S** | H (équipes, membres, stats inventés ; création = pop sans persistance) |
| chat_page | Athlète | **S** | H (bot par mots-clés + `Future.delayed`) |
| challenges_page | Athlète | **S** | H (3 défis codés, 2 boutons vides) |
| coaches_page / coach_detail | Athlète | **S** | H (4 profils Unsplash, note/prix factices) |
| nutritionists_page / nutritionist_detail | Athlète | **S** | H (idem) |
| ask_me_gym_page | Athlète | F | R (AiProxyService/edge function, connectivity banner) |
| calories_calculator_page | Athlète | F | R (GroqService + plats tunisiens) |
| subscription_page | Tous | D | D (paiements simulés, banner explicite) |

**Décompte** : 24 F + 13 P + 5 D + 14 S + 2 annexes (1 vue, 1 export) = 58. (~40 % réellement opérationnel.)

**Aucun résultat IA fictif non étiqueté** : ask_me_gym et calories_calculator passent par de vrais services. Le seul « faux IA » est le chatbot social (P0-4).

**Accès par rôle** : la visibilité des menus est correcte (MainNavigation adapte les onglets), **mais la table `routes:` ne protège que `/workouts`** : toutes les routes `/admin/*`, `/coach/*`, `/nutritionist/*` sont constructibles sans vérification de rôle (P0-1). Incohérence de rôle Admin : `AuthService.isAdmin()` teste `'Admin'` alors que main.dart/profile_page testent `'Administrator' || 'Superuser'` (P1-7).

---

## 5. Bugs confirmés (priorisés)

### P0 — Bloquant (5)

1. **Aucune garde de rôle sur les routes admin/coach/nutritionniste** (`main.dart:190-249`) — un athlète authentifié peut ouvrir `/admin/users`, `/coach/create_program`, `/nutritionist/meals` via `Navigator.pushNamed`. Élévation de privilèges fonctionnelle.
2. **Réinitialisation de mot de passe factice** (`forgot_password_page.dart:67-73`) — « Un email a été envoyé » sans aucun service appelé.
3. **Pain report sans bouton d'envoi ni persistance** (`pain_report_page.dart`) — données saisies perdues, le coach ne voit rien.
4. **Chatbot factice présenté comme assistant** (`chat_page.dart:24-70`) — mapping mots-clés + latence simulée. Contrevient à « ne jamais inventer de résultats IA ».
5. **Scan code-barres sans caméra, base à 1 produit** (`barcode_scan_page.dart:18-30`) — promesse UI (« Pointez votre caméra ») fausse.

### P1 — Fonctionnel (9)

6. RPE sans persistance (`rpe_feedback_page.dart:241`).
7. Incohérence de rôles Admin (`auth_service.dart:125-127` vs `main.dart:266`, `profile_page.dart:136`).
8. Vidéos d'exercices mortes (`exercise_data.dart:12-66`, 4 URLs example.com).
9. Équipes admin fictives (`admin_team_management_page.dart:42-83`, 4 équipes en dur).
10. Listes sociales entièrement factices (coaches/nutritionists/teams/team_detail/coach_detail — profils, prix, notes, stats inventés).
11. Création d'équipe factice (`create_team_page.dart:36-41` — pop sans persistance).
12. Boutons sans action : `meal_plan_page.dart:60` (FAB), `challenges_page.dart:95,151`, `teams_page.dart:328` (« Rejoindre »).
13. TODO de création de programme (`create_program_page.dart:78,93` — sélection/planification d'exercices non implémentées).
14. Eau et calories non persistés (`water_tracker_page.dart:17-19`, `calories_page.dart:17-30`).

### P2 — UX (6)

15. Liens sociaux et aide morts (`profile_page.dart:280,360-375` — domaines inexistants).
16. Partage stub (`profile_page.dart:79-72`).
17. Thème incohérent : ~20 pages en vert Material legacy (`0xFF2E7D32`/`0xFF4CAF50`) au lieu d'Athletic Dark/lime (admin_dashboard, diet/*, progress/*, social/*, forgot_password, etc.).
18. Muscle map 3D = Astronaut de démonstration, sélection par grille de cartes, pas sur le maillage.
19. Constantes de routes mortes (`app_routes.dart:62-63`).
20. Compteur de séance sans persistance ni transmission au résumé (qui affiche des données d'exemple).

### P3 — Cosmétique (3)

21. Accents français manquants/fautes (pain_report : « Legere/Moderee/Severe » ; ramadan_mode : « adaptes au jeune » ; chat : « Je recommende »).
22. Stats sociales affichées comme vraies alors qu'inventées (affichage, doublon de P1-10).
23. `exercice_detail` : action « voir la vidéo » mène à une erreur web (doublon UI de P1-8).

Bugs du run précédent vérifiés corrigés : overflow `workout_card` (Flexible/ellipsis) ✅ ; entête `workout_detail` via `SportImage` avec placeholder ✅ ; 0 occurrence `assets/images/` dans `lib/` (7 fixtures de test valides) ✅ ; plus de routes dupliquées ✅.

---

## 6. Gaps CDC v2 (existant vs demandé)

| Fonctionnalité CDC v2 | État | Gap principal |
|---|---|---|
| Thème Athletic Dark | Partiel | Tokens + `SportEnergyTheme` existent et appliqués dans main.dart, mais ~15-20 écrans en vert Material legacy + couleurs Google inline. |
| Catalogue vidéos | Partiel (structure sans média) | `videoUrl` factices, aucun lecteur (`video_player` absent), pas de modèle `ExerciseMedia` (licence, miniature, durée), champs CDC manquants au modèle `Exercise` (muscles, respiration, erreurs, matériel). |
| Modèles 3D interactifs | Partiel (prototype démo) | `model_3d_viewer` + muscle_map existent mais Astronaut.glb ; pas de meshes musculaires sélectionnables, pas d'équipements 3D, pas d'animations. `model_viewer_plus` (WebView) ne permet pas la sélection de mesh — évaluer `flutter_3d_controller`/`flutter_scene`. |
| Affiches de campagne 3D | **Absent** | Aucun asset, modèle, route ni écran. |
| Profil intelligent + IMC | Partiel | `IMCCard` déterministe validé + bornes testées (50-280 cm / 2-650 kg), `users.height/weight` en DB. Manquent : table `body_measurements` (historique), graphiques réels, objectifs, outliers, balances/Health Connect. body_metrics/progress_charts = statiques DEMO. |
| Computer Vision (squat/curl) | **Absent** | Aucune dépendance caméra/TFLite/ML Kit/MediaPipe, aucun code pose. |
| AI Adaptive Coach | Absent (préalables partiels) | CRUD manuel uniquement ; RPE collecté mais non branché ; ask_me_gym = Q&A générique. |
| Nutrition Vision | **Absent** | Pas d'`image_picker`, aucun service d'analyse d'image. |
| AI Nutrition Coach tunisien | Partiel | 30+ plats + calcul via edge function, MAIS valeurs nutritionnelles non sourcées (estimations), le LLM calcule les calories (contraire au contrat : base CIQUAL/USDA déterministe requise), journal statique DEMO. |
| Recovery / Readiness | Partiel (mock) | Score 72 codé en dur ; pas de données sommeil/HRV ni calcul réel. |
| Smart Progress | **Absent** | Bouton « Photos » inactif, séries statiques, aucun package de graphiques, pas de rapport hebdo. |
| Backend / données réelles | Partiel | Supabase initialisé + 2 edge functions + sync séances, mais SQLite local = source de vérité (auth 100 % locale, JWT/bcrypt client), pas de migrations SQL publiées, fallback clé client, paiement DEMO. |

Résumé : 0 fonctionnalité CDC v2 complète, 8 partielles, 4 absentes (Affiches 3D, CV, Nutrition Vision, Smart Progress).

**Sécurité/permissions (préalables phases 5/6)** :
- Android : seule `INTERNET` déclarée. Manquent `CAMERA` (bloquant CV), `RECORD_AUDIO` (si feedback vocal), stockage média (Android ≤12 : `READ/WRITE_EXTERNAL_STORAGE` ; 13+ : `READ_MEDIA_IMAGES/VIDEO`).
- iOS : aucune `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` / `NSPhotoLibraryAddUsageDescription` — crash garanti au premier accès caméra.

**Clés API** : aucune clé en dur dans le code commité (vérifié `git grep` : 0 match). `.env` local (non versionné, jamais dans l'historique) contient des clés réelles : `SUPABASE_ANON_KEY=sb_publishable_P9…` (masquée) et `OPENROUTER_API_KEY=sk-or-v1-abbb…` (masquée). Recommandation : rotation de la clé OpenRouter si déjà divulguée. Le secret JWT par défaut `'dev-secret-change-in-production'` reste un risque si `JWT_SECRET` n'est pas défini en prod.

**Performance** : 23 fichiers > 300 lignes (max 709) ; 2 listes réellement non-lazy (`assign_program_page`, `body_metrics_page`) ; 8 anti-patterns `shrinkWrap: true` imbriqués dans `SingleChildScrollView` ; 1 `itemCount` hardcodé (`team_detail_page:86`) ; ~28 `ListView.builder` corrects ; aucun asset image bundlé (pas de dossier `assets/` ni entrée pubspec) — pipeline d'assets à créer.

---

## 7. Dépendances à ajouter pour les phases 1-7

Environnement : Dart 3.14.0 effectif, Flutter 3.50.1 stable. Compatibilité jugée sur ce couple.

| Package | Phase | Compatibilité / Remarques |
|---|---|---|
| `video_player` (~2.14.x) | 2 (vidéos) | ✅ Plugin officiel. `chewie` optionnel pour les contrôles (vitesse 0.5x-2x gérable en custom). |
| `camera` (+ `camera_android`/`camera_avfoundation`) | 5 (CV) | ✅ Maintenu flutter.dev. |
| `google_mlkit_pose_detection` (~0.14+) | 5 (CV) | ✅ Le plus direct pour Flutter (on-device, aucune clé, 33 landmarks) ; suffit pour squat/curl. |
| `tflite_flutter` (MoveNet) | 5 (alternative) | ⚠ Historiquement inégalement maintenu ; à n'adopter qu'après vérification pub.dev et benchmark (le CDC demande la comparaison MediaPipe/MoveNet). |
| `fl_chart` | 4, Smart Progress | ✅ Standard de facto ; aucun package de charts aujourd'hui. |
| `image_picker` (+ `image_picker_for_web` optionnel) | 6 (Nutrition Vision) | ✅ Plugin officiel. |
| `health` (~v11+) | 4, Recovery | ✅ Nécessite scopes Android + consentement explicite. |
| `permission_handler` | 5, 6 | ✅ Requis dès la phase CV. |
| `flutter_secure_storage` | 7 (auth) | ✅ Recommandé pour la migration auth Supabase (stockage jetons). |
| `flutter_3d_controller` ou `flutter_scene` (vs `model_viewer_plus` déjà présent) | 3 | Décision au prototype sur appareil réel ; `model_viewer_plus` (WebView) ne permet pas la sélection de mesh individualisée. |
| `google_mlkit_image_labeling` ou LLM multimodal côté Edge Function | 6 | ✅ ML Kit compatible ; l'analyse fine des plats est plus fiable via edge function multimodale (clé jamais dans le client). |
| Migrations SQL Supabase + RLS (pas un package) | 7 | `sqflite` existant suffit côté local. |

Points de vigilance : `material_ui` (import non standard) à vérifier dans chaque nouveau widget ; tout nouveau flux IA doit passer exclusivement par les edge functions (supprimer le fallback `GroqService` clé client) ; licences des assets (`example.com`, `Astronaut.glb`) non exploitables commercialement — sourcing (QEVD, Mendeley, production propre) préalable à toute intégration ; base nutritionnelle tunisienne à resourcer CIQUAL 2025 / USDA (le LLM ne doit que reformater, jamais calculer).

---

## 8. Risques et décisions en attente

**Risques transverses**
1. Double helper SQLite sur la même DB avec versions contradictoires (v5 vs v2) — risque d'intégrité n°1.
2. Aucune base technique vidéo/caméra/ML : les phases 2/3/5/6 partent de zéro techniquement.
3. GroqService : clé LLM côté client, contredit l'architecture edge function.
4. Données factices persistantes non étiquetées (équipes, stats communauté, permissions, social, meal plan, barcode).
5. `material_ui` 1.1.0 non standard.
6. **Traité pour les nouvelles bases** : le seed admin connu est supprimé ; l'approvisionnement d'un administrateur local reste à définir.
7. Edge functions `--no-verify-jwt` + CORS `*` : quota IA consommable par des tiers.
8. `SyncService` : réponses IA hors ligne perdues après rejeu.
9. `AthleteDashboardProvider` non enregistré dans le MultiProvider — mécanisme exact non déterminé, à vérifier.
10. `/progress` absent de la table `routes:` — à confirmer.

**Décisions en attente (arbitrage utilisateur)**
- D1 : migration auth vers Supabase (supprime JWT/bcrypt client et clé IA client) — prérequis recommandé de toutes les features IA persistantes.
- D2 : pour les écrans P0-2/3/4/5 (reset password, pain report, chat, barcode) : brancher sur de vrais services ou retirer/masquer jusqu'à implémentation.
- D3 : choix 3D (`model_viewer_plus` vs `flutter_3d_controller` vs `flutter_scene`) — trancher au prototype sur appareil réel.
- D4 : choix pose detection (ML Kit vs MediaPipe vs MoveNet) — benchmark demandé par le CDC.
- D5 : traitement des écrans sociaux factices : brancher sur la DB réelle ou étiqueter DEMO.
- D6 : abonnement/paiement : rester en DEMO ou intégrer un prestataire réel (Konnect/Stripe).

---

## 9. Plan d'action recommandé (ordre des phases)

Estimations indicatives de charge (junior-mid, jours-homme) :

| # | Action | Charge estimée | Justification |
|---|---|---|---|
| 0a | **Correctifs P0 sécurité** : garde de rôle sur toutes les routes, unification du rôle admin, secret JWT obligatoire, verrouillage edge functions (JWT + rate limiting), rotation clé OpenRouter | 3-4 j | Sans cela, toute nouvelle feature expose l'admin. |
| 0b | **Fusion des helpers SQLite** (une seule version de `sport_energy.db`) + seed admin robuste | 2 j | Risque d'intégrité n°1. |
| 1 | **Phase 1 (données)** : consolidation du pipeline déjà amorcé (`data/` : wger, CIQUAL, free_exercise_db, catalogues processed) + documentation licences | 2-3 j | Base de tout ce qui suit ; déjà partiellement en place (commits `4fa79e5`, `5bfc3db`). |
| 2 | **Phase 2 (vidéos)** : `video_player`, modèle `ExerciseMedia`, lecteur robuste (vitesse, plein écran, erreurs), sourcing sous licence, champs CDC (muscles, respiration, erreurs, matériel) | 5-7 j | Impact utilisateur immédiat ; supprime P1-8. |
| 3 | **Phase 4 (profil/mesures)** : table `body_measurements`, historique, `fl_chart`, objectifs, remplacement des écrans DEMO body_metrics/progress_charts ; brancher RPE et pain report sur la persistance | 5-6 j | Le calcul IMC est déjà validé ; supprime P0-3, P1-6, P1-14. |
| 4 | **Phase 5 (CV MVP)** : `camera` + `google_mlkit_pose_detection`, squelette overlay, machine à états squat/curl, comptage, feedback, permissions Android/iOS, benchmark ML Kit/MediaPipe/MoveNet | 8-10 j | Prototype avant extension. |
| 5 | **Phase 6a (nutrition)** : base sourcée CIQUAL/USDA + plats tunisiens, calcul déterministe, journal réel, puis Nutrition Vision (`image_picker` + edge multimodale) | 6-8 j | Supprime le calcul LLM des valeurs. |
| 6 | **Phase 7 (backend)** : auth Supabase, migrations SQL versionnées + RLS, suppression fallback clé client, quotas, mode hors ligne complété | 6-8 j | Préférable avant les features IA avancées persistantes. |
| 7 | **Phase 3 (3D + affiches)** : anatomie GLB multi-meshes, sélection de muscle, équipements 3D, affiches de campagne, fallback 2D | 8-12 j | Après décision D3. |
| 8 | **Phase 6b (IA avancée)** : Adaptive Coach, Recovery réel, Smart Progress (rapports hebdo), ask-me-gym étendu — tous via edge functions avec calculs déterministes en services testables | 10-14 j | Dépend des historiques créés en étapes 3/5/6. |
| 9 | **Phase 8 (tests/optimisation)** : tests écrans/routes/boutons, refactor des 4 fichiers > 600 lignes, listes lazy, pipeline d'assets optimisé, build release | 5-6 j | Fin de cycle. |

Total indicatif : **60-80 jours-homme**. Chaque phase sur sa branche dédiée, validation utilisateur entre les phases, conformément au CDC.

---

*Audit réalisé sans modification du code source. Toute information absente des findings est notée « non déterminée ».*
