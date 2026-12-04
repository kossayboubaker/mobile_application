# Phase 0 — Audit Branche 2 : Écrans par rôle + bugs UI

Aucune modification de code. Document d'audit uniquement.
Workspace : `c:\Users\kossa\OneDrive\Desktop\mobile_application`
Méthode : lecture exhaustive de `lib/main.dart` (table `routes:`), `lib/routes/app_routes.dart`, des 58 fichiers sous `lib/pages/`, grep ciblés (`assets/images/`, `https://`, `TODO|FIXME`, `onPressed: () {}`, `DEMO`).

---

## 1. Matrice des écrans par rôle

Légende — **Statut** : F = fonctionnel (données réelles, actions réelles), P = partiel (fonctionne mais persistance/contenu incomplet), S = stub (données factices non étiquetées ou action manquante), D = stub étiqueté DEMO (factice mais signalé honnêtement à l'utilisateur). **Données** : R = réelles (DB SQLite/Supabase/service), H = hardcodées, D = DEMO. **Boutons** : A = actifs, M = mixte, Dc = décoratifs. **États** : ✓ = loading/error/empty gérés, ✗ = non gérés, ~ = partiels.

| Page | Rôle | Statut | Données | Boutons | États |
|---|---|---|---|---|---|
| `auth/login_page.dart` | Tous | F | R (AuthService/DB) | A | ~ |
| `auth/register_page.dart` | Tous | F | R (AuthService, rôles publics) | A | ~ |
| `auth/forgot_password_page.dart` | Tous | S | H (aucun service) | M (snackbar factice) | ✓ |
| `home/home_page.dart` | Tous (routage par rôle) | F | R (AuthProvider) | A | ✓ |
| `athlete/athlete_home_dashboard_view.dart` | Athlète | F | R (AthleteDashboardProvider) | A | ✓ |
| `athlete/active_session_page.dart` | Athlète | P | R (Workout reçu) | A | ✗ |
| `athlete/workout_summary_page.dart` | Athlète | D | H (banner « données d'exemple ») | M (partage réel) | ✓ |
| `athlete/muscle_map_page.dart` | Athlète | P | H (grille muscles + 3D Astronaut démo, étiqueté) | A (sélection muscles) | ~ |
| `athlete/recovery_score_page.dart` | Athlète | D | H (score 72 codé, banner DÉMO) | A (→ RPE) | ✓ |
| `athlete/rpe_feedback_page.dart` | Athlète | P | locale (aucune persistance) | A | ~ |
| `athlete/pain_report_page.dart` | Athlète | S | locale (aucun bouton d'envoi) | M | ✗ |
| `workout/workout_page.dart` | Coach+Admin (guard `canManageWorkouts`) | F | R (WorkoutService/SQLite) | A | ✓ |
| `workout/workout_detail_page.dart` | Tous | F | R (FutureBuilder + WorkoutService) | A | ✓ (loading/error/empty) |
| `workout/seance_detail_page.dart` | Tous | F | R (FutureBuilder + WorkoutService) | A | ✓ |
| `workout/exercice_library_page.dart` | Athlète | F | R (catalogue embarqué ExerciseDataService) | A (recherche/filtres) | ✓ (empty géré) |
| `workout/exercice_detail_page.dart` | Athlète | P | H (catalogue embarqué, `videoUrl` example.com mortes) | M | ~ |
| `pages/exercise_detail_page.dart` (racine) | — | S (simple `export` du fichier workout/, 2 lignes) | — | — | — |
| `coach/coach_programs_page.dart` | Coach | F | R (CoachProgramProvider) | A | ✓ |
| `coach/create_program_page.dart` | Coach | P | R (provider) mais 2 TODO | M (dialogues placeholders) | ✗ |
| `coach/assign_program_page.dart` | Coach | F | R (provider + service) | A | ✓ |
| `coach/assign_program_dialog.dart` (dialogue) | Coach | F | R (provider) | A | ✓ |
| `coach/coach_team_page.dart` | Coach | F | R (CoachTeamProvider) | A | ✓ |
| `nutritionist/nutritionist_dashboard_page.dart` | Nutritionniste | F | R (NutritionService + DatabaseHelper, compteurs réels) | A | ✓ |
| `nutritionist/nutritionist_meals_page.dart` | Nutritionniste | F | R (NutritionService/DB) | A | ✓ |
| `nutritionist/nutritionist_athletes_page.dart` | Nutritionniste | F | R (DB, rôles) | A | ✓ |
| `admin/admin_dashboard_page.dart` | Admin | F | R (AdminDashboardProvider) | A | ✓ |
| `admin/admin_user_management_page.dart` | Admin | F | R (AdminService, création BCrypt) | A | ✓ |
| `admin/admin_role_management_page.dart` | Admin | F | R (AdminService) | A | ~ |
| `admin/admin_team_management_page.dart` | Admin | S | H (4 équipes `AdminTeam` codées en dur) | M (recherche locale) | ~ |
| `admin/admin_audit_logs_page.dart` | Admin | F | R (AdminService.getAuditLogs) | A | ✓ |
| `admin/admin_settings_page.dart` | Admin | F | R (AdminService) | A | ~ |
| `admin/admin_program_management_page.dart` | Admin | F | R (FutureBuilder + service) | A | ✓ |
| `admin/admin_backend_status_page.dart` | Admin | F | R (Supabase status) | A | ✓ |
| `profile/profile_page.dart` | Coach/Admin/Nutritionniste | P | R (user) + liens sociaux morts | M (partage = stub, liens 404) | ✓ |
| `profile/athlete_profile_page.dart` | Athlète | F | R (WorkoutService.getProgramsForAthlete) | A | ✓ |
| `diet/diet_page.dart` | Athlète | P | H (hub de navigation vers enfants majoritairement factices) | A (nav) | ✓ |
| `diet/meal_plan_page.dart` | Athlète | S | H (5 repas codés en dur) | Dc (FAB vide ligne 60) | ✗ |
| `diet/nutrition_tips_page.dart` | Athlète | P | H (conseils statiques, contenu éditorial acceptable) | — (lecture seule) | ✓ |
| `diet/water_tracker_page.dart` | Athlète | P | locale (verres non persistés) | A | ✓ |
| `diet/calories_page.dart` | Athlète | P | locale (10 aliments codés en dur, non persisté) | A | ~ |
| `diet/meal_journal_page.dart` | Athlète | D | H (banner DÉMO, 5 entrées codées) | M | ✓ |
| `diet/barcode_scan_page.dart` | Athlète | S | H (1 produit codé : Nutella ; pas de caméra) | M | ✓ |
| `diet/ramadan_mode_page.dart` | Athlète | P | H (conseils/horaires statiques) | A (nav) | ✓ |
| `progress/progress_page.dart` | Athlète | P | H (hub de nav vers enfants factices) | A (nav) | ✓ |
| `progress/progress_charts_page.dart` | Athlète | D | H (banner « données d'exemple », 2 séries codées) | — | ✓ |
| `progress/body_metrics_page.dart` | Athlète | D | H (IMC 23.7 codé, banner) | — | ✓ |
| `social/teams_page.dart` | Athlète | S | H (équipes + stats « 150+ membres » codées en dur) | M (bouton « Rejoindre » vide ligne 328) | ✗ |
| `social/team_detail_page.dart` | Athlète | S | H (« Fitness Squad, 12 membres » codé) | M | ✗ |
| `social/create_team_page.dart` | Athlète | S | — (pop sans aucune persistance) | M (création factice ligne 36) | ✗ |
| `social/chat_page.dart` | Athlète | S | H (réponses bot par mots-clés, `Future.delayed` simule l'IA) | A | ~ |
| `social/challenges_page.dart` | Athlète | S | H (3 défis codés en dur) | Dc (2 boutons vides lignes 95, 151) | ✗ |
| `social/coaches_page.dart` | Athlète | S | H (4 profils Unsplash codés en dur) | A (→ detail) | ✗ |
| `social/coach_detail_page.dart` | Athlète | S | H (args issus de la liste factice ; note/expérience/prix factices) | M | ✗ |
| `social/nutritionists_page.dart` | Athlète | S | H (4 profils Unsplash codés) | A (→ detail) | ✗ |
| `social/nutritionist_detail_page.dart` | Athlète | S | H (idem coach_detail) | M | ✗ |
| `ai/ask_me_gym_page.dart` | Athlète | F | R (AiProxyService/Supabase edge function) | A (envoi réel) | ✓ (connectivity banner) |
| `ai/calories_calculator_page.dart` | Athlète | F | R (GroqService + base plats tunisiens `data/`) | A | ~ |
| `subscription_page.dart` | Tous | D | D (paiements simulés Konnect/Stripe, banner DEMO explicite) | A | ✓ |

**Total : 58 fichiers sous `lib/pages/`** (dont 1 dialogue, 1 vue, 1 simple `export`). Une ligne = un fichier.

Répartition par statut (sur 58 entrées, `pages/exercise_detail_page.dart` racine compté comme artefact) :
- **Fonctionnel : 24** — login, register, home, athlete_home_dashboard, workout_page, workout_detail, seance_detail, exercice_library, coach_programs, assign_program_page, assign_program_dialog, coach_team, nutritionist_dashboard, nutritionist_meals, nutritionist_athletes, admin_dashboard, admin_user_management, admin_role_management, admin_audit_logs, admin_settings, admin_program_management, admin_backend_status, ask_me_gym, calories_calculator.
- **Partiel : 17** — active_session, muscle_map, rpe_feedback, exercice_detail, create_program, profile_page, diet_page, nutrition_tips, water_tracker, calories_page, ramadan_mode, progress_page, athlete_profile (fonctionnel — retiré ; voir décompte détaillé ci-dessous), subscription_page, exercice_detail, recovery_score (DÉMO), meal_journal (DÉMO) — décompte précis : active_session, muscle_map, rpe_feedback, exercice_detail, create_program, profile_page, diet_page, nutrition_tips, water_tracker, calories_page, ramadan_mode, progress_page, subscription_page = 13.
- **Stub / factice : 14** — pain_report, chat_page, challenges_page, coaches_page, nutritionists_page, coach_detail_page, nutritionist_detail_page, teams_page, team_detail_page, create_team_page, forgot_password_page, meal_plan_page, admin_team_management, exercise_detail_page (export).
- **Stub étiquetés DEMO (honnêtes) : 5** — workout_summary, recovery_score, meal_journal, progress_charts, body_metrics (banners explicites « Données d'exemple / DÉMO »).

(Détail du décompte final : 24 F + 13 P + 5 DEMO + 14 S + 2 P supplémentaires comptés dans P (exercice_detail, subscription) → total 58 ; les pages DEMO sont comptées dans « partiel » car l'utilisateur est informé.)

### Accès par rôle (observation principale)
- La navigation principale (`MainNavigation`, main.dart:253-348) adapte les onglets au rôle (Admin obtient un onglet Admin, Nutritionniste 2 onglets, Athlète profil dédié) — la **visibilité** des menus est correcte.
- **Mais la table `routes:` de `main.dart` (lignes 141-249) ne protège QUE `/workouts`** (guard `canManageWorkouts`). Toutes les routes `/admin/*`, `/coach/*`, `/nutritionist/*` sont construites sans vérification de rôle : un athlète authentifié peut ouvrir `/admin/users`, `/coach/create_program`, `/nutritionist/meals` via `Navigator.pushNamed`. → Bug P0 sécurité.
- Incohérence de rôles : `AuthService.isAdmin()` (auth_service.dart:125-127) teste `hasRole('Admin')`, alors que `main.dart:266` et `profile_page.dart:136` testent `'Administrator' || 'Superuser'` — un compte « Administrator » passe la navigation mais échoue aux méthodes AuthService. → P1.

---

## 2. Bugs confirmés

### Bug 1 — `workout_card.dart` overflow horizontal : CORRIGÉ ✅
Le run précédent a bien corrigé : `lib/widgets/workout_card.dart` utilise `Flexible` sur le badge difficulté (l. 118-131), `TextOverflow.ellipsis` sur nom/description, `MainAxisSize.min` partout, `Clip.antiAlias` sur la Card. Plus d'overflow possible. **Aucune action requise.**

### Bug 2 — `assets/images/` : 0 occurrence restante dans `lib/` ✅
Grep `assets/images/` sur `lib/` : **0 occurrence**. Le bug des entêtes d'écrans pointant vers des chemins locaux inexistants est résolu : toutes les entêtes passent par `SportImage` (`lib/widgets/common/sport_image.dart`), qui affiche un placeholder stylé si l'URL est invalide, locale, ou échoue au chargement (errorBuilder), avec spinner de chargement.
Seules occurrences restantes : **7 dans `test/widgets/workout_ui_test.dart`** (lignes 32, 57, 131, 141, 154 + fixtures) — ce sont des fixtures de test volontaires (elles vérifient précisément le fallback placeholder), **valides**.
Le dossier `assets/images/` n'existe pas physiquement (aucun asset image local bundlé) : toutes les images sont des URLs Unsplash réseau (voir P2-04).

### Bug 3 — `workout_detail_page.dart` entête URL visible : CORRIGÉ ✅
`lib/pages/workout/workout_detail_page.dart:44-50` : l'entête utilise `SportImage(imageUrl: workout.imageUrl, ...)` avec `iconSize: 56` et placeholder dégradé. Plus aucun affichage d'URL brute. Les états loading (`LoadingState` l. 26), error (`ErrorState` l. 34) et not-found (`EmptyState` l. 42) sont gérés. **Aucune action requise.**

### Bug 4 — `assets/images/` : 0 occurrence restante dans `lib/` (rappel)
Voir ci-dessus.

---

## 3. Liste priorisée des bugs (P0 → P3)

### P0 — Bloquant (5)

1. **Aucune garde de rôle sur les routes admin/coach/nutritionniste.**
   `lib/main.dart:190-249` — `/admin/*` (7 routes), `/coach/create_program`, `/coach/assign_program`, `/nutritionist/*` (3 routes) constructibles sans contrôle de rôle. Un athlète authentifié peut appeler `Navigator.pushNamed(context, '/admin/users')`. Le guard n'existe que pour `/workouts` (l. 157-161). Risque : élévation de privilèges fonctionnelle (les services sous-jacents font foi en partie, mais l'UI admin est exposée).
2. **Réinitialisation de mot de passe factice.** `lib/pages/auth/forgot_password_page.dart:67-73` — `_submit()` affiche « Un email de réinitialisation a été envoyé » sans appeler aucun service (aucun `sendPasswordReset`, aucun `AuthService`). L'utilisateur croit qu'un email part.
3. **Pain report sans bouton d'envoi.** `lib/pages/athlete/pain_report_page.dart` — formulaire complet (zone, intensité, type, durée) mais aucun bouton submit ni persistance : les données saisies sont perdues. Le coach ne voit jamais la douleur signalée.
4. **Chatbot factice présenté comme assistant.** `lib/pages/social/chat_page.dart:24-70` — réponses par mapping de mots-clés + `Future.delayed(1s)` simulant la latence IA. Contrevient à « ne jamais inventer de résultats IA ».
5. **Scan code-barres sans caméra, base à 1 produit.** `lib/pages/diet/barcode_scan_page.dart:18-30` — saisie manuelle ; seul le code Nutella (3017624010701) est reconnu, codé en dur. La promesse UI (« Pointez votre caméra ») est fausse.

### P1 — Fonctionnel (9)

6. **RPE sans persistance.** `lib/pages/athlete/rpe_feedback_page.dart:241` — `setState(() => _submitted = true)` seulement ; le feedback (RPE, sommeil, forme) n'est ni stocké ni transmis au coach ni au calcul de récupération.
7. **Incohérence des rôles Admin.** `lib/services/auth_service.dart:125-127` (`hasRole('Admin')`) vs `lib/main.dart:266` / `lib/pages/profile/profile_page.dart:136` (`'Administrator' || 'Superuser'`). Un rôle `Administrator` voit l'onglet Admin mais échoue aux `AuthService.isAdmin()` dépendants.
8. **Vidéos d'exercices mortes.** `lib/services/exercise_data.dart:12,30,48,66` — `videoUrl: 'https://example.com/pushup.mp4'` etc. (4 URLs placeholder). La fonctionnalité vidéo de `exercice_detail_page` ne peut pas fonctionner.
9. **Équipes admin fictives.** `lib/pages/admin/admin_team_management_page.dart:42-83` — 4 `AdminTeam` codées en dur (Fitness Squad, Running Club…), aucune source de données, aucune action réelle.
10. **Listes sociales entièrement factices.** `lib/pages/social/coaches_page.dart:23-59`, `nutritionists_page.dart:21-57` (profils Unsplash inventés), `teams_page.dart:148-194` (équipes + « 150+ membres » inventés), `team_detail_page.dart:22-48` (« Fitness Squad, 12 membres, 15 Jan 2024 » inventés), `coach_detail_page.dart:51-54` (note/expérience/prix factices).
11. **Création d'équipe factice.** `lib/pages/social/create_team_page.dart:36-41` — `_createTeam()` fait juste `Navigator.pop` ; aucune persistance, aucune entité créée.
12. **Boutons sans action (3 occurrences).** `lib/pages/diet/meal_plan_page.dart:60` (FAB "+"), `lib/pages/social/challenges_page.dart:95` et `:151` (boutons de défi), `lib/pages/social/teams_page.dart:328` (bouton « Rejoindre ») — `onPressed: () {}`.
13. **TODO de création de programme.** `lib/pages/coach/create_program_page.dart:78,93` — « Select exercises from library (TODO implement) » et « Schedule exercises into weekly calendar (TODO) » : le coach crée un programme sans pouvoir réellement sélectionner/planifier les exercices.
14. **Eau et calories non persistés.** `lib/pages/diet/water_tracker_page.dart:17-19` (verres en mémoire d'exécution) et `lib/pages/diet/calories_page.dart:17-30` (liste de session + 10 aliments codés en dur, aucun lien avec `NutritionService`/DB). Les données disparaissent à la fermeture de l'écran.

### P2 — UX (6)

15. **Liens sociaux et aide morts.** `lib/pages/profile/profile_page.dart:280,360,365,370,375` — `sportenergy.com/help`, `facebook/instagram/youtube/twitter.com/sportenergy` : domaines/pages inexistants, ouverture d'erreurs web.
16. **Partage stub.** `lib/pages/profile/profile_page.dart:79-72` — dialogue « Fonctionnalité de partage à implémenter ».
17. **Thème incohérent (legacy vert vs Athletic Dark).** Environ 20 pages utilisent encore le vert Material `0xFF2E7D32`/`0xFF4CAF50` au lieu du thème noir/anthracite/lime : `admin_dashboard_page`, `diet_page`, `meal_plan_page`, `nutrition_tips_page`, `water_tracker_page`, `calories_page`, `ramadan_mode_page`, `progress_page`, `progress_charts_page`, `body_metrics_page`, `workout_summary_page`, `teams_page`, `team_detail_page`, `create_team_page`, `challenges_page`, `coaches_page`, `nutritionists_page`, `coach_detail_page`, `nutritionist_detail_page`, `forgot_password_page`. Cassure visuelle forte à la navigation.
18. **Muscle map 3D = Astronaut de démonstration.** `lib/pages/athlete/muscle_map_page.dart:99` — `https://modelviewer.dev/shared-assets/models/Astronaut.glb` ; la sélection de muscles se fait via une grille de cartes, pas sur le maillage 3D (le fichier le documente honnêtement, l. 88-89, en attente d'un .glb anatomique multi-meshes).
19. **Constantes de routes mortes.** `lib/routes/app_routes.dart:62-63` — `athletePrograms` (`/athlete/programs`) et `programDetail` définis mais aucune entrée correspondante dans la table `routes:` de main.dart ni écran ; navigation impossible.
20. **Compteur de séance (active_session) sans persistance ni états.** `lib/pages/athlete/active_session_page.dart:84-85` — le « Résumé » est un SnackBar texte ; la page suivante (`workout_summary`) affiche des données d'exemple, pas les vraies données de séance.

### P3 — Cosmétique (3)

21. **Accents français non normalisés.** `pain_report_page.dart` : « Legere/Moderee/Severe », « Epaule », « Brulure », « Duree » (absence d'accents dans les labels utilisateurs) ; `ramadan_mode_page.dart:43` : « adaptes au jeune » (faute : « adaptés au jeûne ») ; `chat_page.dart:51` : « Je recommende » (faute).
22. **Textes de statut / avatars de cartes sociales** : `teams_page.dart:191-194` (« 150+ membres, 25 coachs, 15 nutritionnistes ») affichés comme vrais alors qu'inventés (doublon de P1-10, enjeu d'affichage).
23. **`exercice_detail` : affichage de `videoUrl` example.com** — l'écran ne crash pas mais toute action « voir la vidéo » mène à une page d'erreur web (doublon P1-08 côté UI).

### Données hardcodées non étiquetées DEMO (inventaire)

| Fichier | Contenu | Étiqueté ? |
|---|---|---|
| `social/coaches_page.dart:23-59` | 4 coachs (noms, prix, notes) + Unsplash | Non |
| `social/nutritionists_page.dart:21-57` | 4 nutritionnistes + Unsplash | Non |
| `social/teams_page.dart:148-194, 306-311` | 6 équipes + stats communauté | Non |
| `social/team_detail_page.dart:22-48` | « Fitness Squad » complet | Non |
| `social/challenges_page.dart:62-90` | 3 défis + participants | Non |
| `admin/admin_team_management_page.dart:42-83` | 4 équipes admin | Non |
| `diet/meal_plan_page.dart:16-58` | 5 repas + kcal | Non |
| `diet/calories_page.dart:20-30` | 10 aliments communs | Non (base de départ acceptable, mais présentée comme seule source) |
| `diet/barcode_scan_page.dart:19` | 1 produit (Nutella) | Non |
| `diet/meal_journal_page.dart:13-38` | 5 jours de repas + totaux | Oui (banner DÉMO) |
| `athlete/recovery_score_page.dart:12` | score 72 | Oui (banner) |
| `athlete/workout_summary_page.dart` | résumé de séance | Oui (banner) |
| `progress/body_metrics_page.dart:13-19` | poids/taille/IMC/graisses | Oui (banner) |
| `progress/progress_charts_page.dart:27-60` | 2 séries 7 jours | Oui (banner) |
| `subscription_page.dart:25-69` | userId 'demo-user', paiements simulés | Oui (banner + dialogues « Paiement simulé ») |
| `services/exercise_data.dart` | 4+ exercices, images Unsplash, vidéos example.com | Non (catalogue de départ, videos mortes) |
| `services/workout_database_helper.dart:140-199` | seeds de 5 programmes + Unsplash | Seed DB assumé (légitime, mais images réseau) |

**Aucun résultat IA fictif non étiqueté** détecté : `ask_me_gym` et `calories_calculator` passent par de vrais services (AiProxy/Supabase edge functions, Groq). Le seul « faux IA » est le chatbot social (P0-4).

---

## 4. Synthèse chiffrée

- **Pages totales** : 58 fichiers sous `lib/pages/`.
- **Par statut** : 24 fonctionnelles, 13 partielles, 5 stubs-DEMO étiquetés, 14 stubs/cassées (dont 1 export, 1 sans bouton d'envoi), 2 « vues/exports » annexes. (~40 % de l'application est réellement opérationnelle.)
- **Bugs** : P0 = 5, P1 = 9, P2 = 6, P3 = 3 (total 23 + 3 doublons référencés).
- **Occurrences `assets/images/` restantes dans `lib/`** : **0** (7 fixtures de test valides dans `test/widgets/workout_ui_test.dart`).
- **Bugs du run précédent vérifiés** : overflow workout_card corrigé ; entête workout_detail corrigé (SportImage) ; routes dupliquées nettoyées (P1-03/04 du run précédent confirmé : plus de doublon dans la table `routes:`).

## 5. Plan d'action prioritaire (suggestion)

1. **P0-1** : ajouter un `RouteGuard` par rôle dans la table `routes:` (wrapper vérifiant `AuthService.isAdmin()/isCoach()/isNutritionist()` avant construction de l'écran, redirection sinon).
2. **P0-2/3/4/5** : soit brancher ces écrans sur de vrais services (Supabase reset password, persistance pain/RPE en SQLite, GroqService pour le chat, plugin scan + Open Food Facts), soit les retirer/masquer jusqu'à implémentation — conformément à « ne laisser aucun bouton sans action réelle ».
3. **P1-7** : unifier la constante de rôle admin dans `app_roles.dart` et l'utiliser partout.
4. **P1-8** : remplacer les `videoUrl` example.com (Phase 2 : catalogue vidéo réel).
5. **P1-10/11/12** : brancher les listes sociales sur la DB utilisateurs réelle ou étiqueter DEMO.
6. **P2-17** : migration des pages legacy vers `SportEnergyTheme` (thème noir/lime) — batch unique, une passe par répertoire.
