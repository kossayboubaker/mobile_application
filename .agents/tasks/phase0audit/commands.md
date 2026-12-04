# Phase 0 — Audit : Commandes, Sécurité, Performance (Branche 3)

Date : 2025 (audit, aucune modification du code source)
Workspace : `c:\Users\kossa\OneDrive\Desktop\mobile_application`

---

## 1. COMMANDES

### 1.1 `flutter analyze`

Commande : `cd "c:\Users\kossa\OneDrive\Desktop\mobile_application"; flutter analyze 2>&1`

```
Analyzing mobile_application...                                        \|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/-\|/
No issues found! (ran in 48.9s)

Exit Code: 0
```

**Résultat : 0 erreur, 0 warning, 0 info.**

### 1.2 `flutter test`

Commande : `cd "c:\Users\kossa\OneDrive\Desktop\mobile_application"; flutter test 2>&1`

Sortie brute (résumé, l'exécution complète a été exécutée) :

```
00:00 +0: ...test/data/tunisian_dishes_test.dart
00:15 +1:  TunisianDishesData contient au moins 20 plats
00:15 +2:  TunisianDishesData contient du couscous
00:15 +3:  TunisianDishesData tous les plats ont une portion > 0
00:15 +4:  TunisianDishesData tous les plats ont une catégorie non vide
00:15 +5:  TunisianDishesData contient des plats de catégorie Plat principal
00:15 +6:  allDishes list is not empty
00:15 +7:  allDishes contains items in Plat principal or Entree category
00:15 +8:  allDishes all dishes have defaultPortionG greater than 0
00:15 +9:  allDishes all dishes have a non-empty name
00:15 +10: allDishes all dishes have a non-empty category
00:15 +11: [imc_bounds_test] 50 cm est valide (borne basse)
00:15 +12: [imc_bounds_test] 280 cm est valide (borne haute)
00:15 +13: [imc_bounds_test] 2 kg est valide (borne basse)
00:15 +14: [imc_bounds_test] 70kg / (1.75m)² = 22.86
00:15 +15: [imc_bounds_test] 90kg / (1.65m)² = 33.06 → Obésité
00:15 +16: [imc_bounds_test] 55kg / (1.80m)² = 16.97 → Sous-poids
00:16 +17: [imc_test] IMCData calcule IMC correctement
00:16 +18: IMCData retourne null si taille nulle
00:16 +19: IMCData retourne null si poids nul
00:16 +20: IMCData statut Sous-poids pour IMC < 18.5
00:16 +21: IMCData statut Normal pour IMC entre 18.5 et 25
00:16 +22: IMCData statut Surpoids pour IMC entre 25 et 30
00:16 +23: IMCData statut Obésité pour IMC >= 30
00:16 +24 à +27: [subscription_test] Subscription free/isPremium/toJson-fromJson
00:16 +28: SubscriptionPricing contient des tarifs pour tous les plans
00:16 +29 à +31: PaymentResult success/failure
00:16 +32 à +37: [utilisateur_test] fromJson/toJson/copyWith
00:16 +38 à +40: [auth_provider_test] état initial / logout / canManageWorkouts
00:17 +41: [coach_program_provider_test] instantiation sans crash
00:17 +42: [ai_proxy_test] AiProxyService instantiation sans crash
00:18 +43 à +44: [connectivity_test] instantiation / isOnline bool
00:18 +45: GroqService - configuration instanciation sans crash
00:18 +46: [offline_queue_test] OfflineQueueEntry toMap/fromMap round-trip
00:18 +47 à +49: [session_sync_test] CompletedSession toJson / Repository instantiation / recordSession mode local
00:18 +50 à +52: [supabase_service_test] isConfigured false sans --dart-define / client null / hasSession false
00:18 +53: [workout_service_test] getProgramsForAthlete liste vide
00:18 +54 à +58: [validation_test] bornes IMC null / valides / getIMCStatus
00:19 +59 à +63: [model_3d_viewer_test] affiche le widget / placeholder / hauteur / grille 2 colonnes sans overflow
00:20 +64: IMCCard includes under-18 and athlete disclaimer
00:20 +65: renders exercises on narrow phone without RenderFlex overflow
00:21 +66: SportEnergyTheme and ProgressRing use expected dark/lime tokens
00:21 +66: All tests passed!

Exit Code: 0
```

**Résultat : 66/66 tests passés, 0 échec.**
Fichiers de test : tunisian_dishes, dish, imc_bounds, imc, subscription, utilisateur, auth_provider, coach_program_provider, ai_proxy, connectivity, groq (config), offline_queue, session_sync, supabase_service, workout_service, validation, model_3d_viewer, workout_ui.

### 1.3 `flutter build apk --debug` (build de diagnostic)

Lancé en arrière-plan. Résultat (factual, vérifié sur le disque) :

```
Build succeeded.
Sortie : build\app\outputs\flutter-apk\app-debug.apk
Taille : 231 881 683 octets (~232 MB — debug, non obfusqué, incluant flutter_assets complets)
Horodatage : généré pendant l'audit (15:26)
```

**Résultat : build de diagnostic RÉUSSI.** Aucune erreur de compilation. Remarque : la taille debug (~232 MB) est normale pour un build debug avec toutes les assets, mais confirme l'importance d'un `flutter build apk --release` (ou appbundle) avec tree-shaking/obfuscation pour tout build de production à venir.

---

## 2. SÉCURITÉ

### 2.1 Recherche de clés API / secrets en dur

Périmètre greppé : `.dart` (lib/ + test/), `.ts` (supabase/functions), `.md`, `.json`, `.yaml`.

Patterns recherchés : `api_key`, `apikey`, `secret`, `token`, `anon_key`, `sk-…`, `gsk_…`, `AIza…`, `eyJ…` (JWT), `sb_publishable…`.

**Fichiers commités (git) : aucune clé réelle en dur.** Vérifié aussi par `git grep -E "sb_publishable|sk-or-v1"` sur l'index git : **0 correspondance** (exit 1 = aucun match).

Constatations détaillées (valeurs masquées) :

| Fichier | Ligne | Constat |
|---|---|---|
| `lib/services/groq_service.dart` | 14-15 | Clés lues via `String.fromEnvironment('OPENROUTER_API_KEY' / 'GROQ_API_KEY')` — ✅ correct, aucune clé en dur |
| `lib/services/supabase_service.dart` | 12-14 | `SUPABASE_URL` / `SUPABASE_ANON_KEY` via `String.fromEnvironment` — ✅ correct |
| `lib/services/auth_service.dart` | 21-25 | `JWT_SECRET` via `String.fromEnvironment` avec **valeur par défaut 'dev-secret-change-…'** (⚠️ défaut faible ; voir risques) |
| `supabase/functions/ai-ask/index.ts` | 6-7 | Clés via `Deno.env.get("OPENROUTER_API_KEY"/"GROQ_API_KEY")` — ✅ correct |
| `supabase/functions/ai-calories/index.ts` | 6-7 | Idem — ✅ correct |
| `.env` (NON commité) | 3-4 | Contient des clés réelles : `SUPABASE_ANON_KEY=sb_publishable_P9…` (masquée) et `OPENROUTER_API_KEY=sk-or-v1-abbb…` (masquée). Fichier local uniquement. |

⚠️ **Risques identifiés :**
1. `.env` contient une clé OpenRouter **réelle** et le `sb_publishable` Supabase. Le fichier n'est PAS dans git (voir 2.2), mais il est présent sur le disque de dev. Recommandation : rotation de la clé OpenRouter si elle a déjà été partagée, et ne jamais la copier dans un fichier commité.
2. `auth_service.dart` : secret JWT par défaut `'dev-secret-change-in-production'` en dur comme fallback — si `JWT_SECRET` n'est pas défini en prod, les JWT locaux sont signés avec un secret public connu. À corriger en Phase 7.
3. Edge Functions déployées avec `--no-verify-jwt` (commentaire dans index.ts) + CORS `Access-Control-Allow-Origin: *` : n'importe qui peut appeler les fonctions IA et consommer le quota. À verrouiller en Phase 7.
4. `supabase/functions/*` : CORS wildcard + pas de vérification JWT → pas de quotas IA côté client mobile.

**Clés API exposées dans le code commité : NON (0).** Clés réelles présentes uniquement dans `.env` local non versionné.

### 2.2 `.env` dans `.gitignore`

`.gitignore` (extrait pertinent) :

```
# Secrets
.env
.env.*
secrets.dart
```

- `git check-ignore .env` → `.env` : **OUI, ignoré**.
- `git ls-files | grep "^\.env"` → seul `.env.example` est tracké (valeurs placeholder `your_supabase_publishable_key`, `sk-or-your_openrouter_key`).
- `git log --all -- .env` → **aucun commit historique** contenant `.env`.

**Verdict : .env gitignoré = OUI, et jamais commité dans l'historique.**

### 2.3 Permissions Android — `android/app/src/main/AndroidManifest.xml`

Présentes :
- `android.permission.INTERNET` ✅ (requis Supabase/vidéos)

**Manquantes pour le CDC v2 (à ajouter au moment des phases concernées) :**
- `android.permission.CAMERA` ❌ — indispensable pour Computer Vision (Phase 5) et Nutrition Vision (Phase 6), et scan code-barres existant (`barcode_scan_page.dart` : à vérifier, le plugin camera devrait l'ajouter via manifest merge, mais elle n'est pas déclarée explicitement).
- `android.permission.RECORD_AUDIO` ❌ (si feedback vocal prévu).
- Stockage : rien déclaré ; pour Android ≤ 12 (`READ_EXTERNAL_STORAGE` / `WRITE_EXTERNAL_STORAGE`) et Android 13+ (`READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`) ❌ si export/import de médias (vidéos, photos repas).
- Pas de `usesCleartextTraffic` declaré (bon : HTTPS imposé par défaut).

### 2.4 Permissions iOS — `ios/Runner/Info.plist`

Fichier présent, inspecté. **Aucune clé `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSMicrophoneUsageDescription`** ❌.

**Manquantes pour le CDC v2 :**
- `NSCameraUsageDescription` — obligatoire pour Computer Vision / coach caméra (Phase 5) ; sans elle, l'app crash au premier accès caméra sur iOS.
- `NSPhotoLibraryUsageDescription` — pour sélection de photos repas (Nutrition Vision).
- `NSPhotoLibraryAddUsageDescription` — si sauvegarde de captures/rapports.

---

## 3. PERFORMANCE

### 3.1 Fichiers Dart de `lib/` > 300 lignes (compte exact)

| Lignes | Fichier |
|---|---|
| 709 | lib/pages/admin/admin_team_management_page.dart |
| 675 | lib/pages/diet/calories_page.dart |
| 672 | lib/pages/athlete/athlete_home_dashboard_view.dart |
| 559 | lib/main.dart |
| 524 | lib/widgets/add_edit_workout_dialog.dart |
| 494 | lib/widgets/common/sport_energy_ui.dart |
| 447 | lib/services/pdf_service.dart |
| 430 | lib/pages/social/chat_page.dart |
| 428 | lib/widgets/imc_card.dart |
| 422 | lib/pages/social/teams_page.dart |
| 421 | lib/pages/profile/profile_page.dart |
| 413 | lib/pages/profile/athlete_profile_page.dart |
| 407 | lib/pages/auth/register_page.dart |
| 403 | lib/services/database_helper.dart |
| 388 | lib/services/workout_database_helper.dart |
| 382 | lib/pages/admin/admin_user_management_page.dart |
| 362 | lib/pages/diet/ramadan_mode_page.dart |
| 350 | lib/pages/auth/login_page.dart |
| 348 | lib/pages/athlete/pain_report_page.dart |
| 347 | lib/pages/athlete/rpe_feedback_page.dart |
| 323 | lib/pages/subscription_page.dart |
| 307 | lib/data/dishes_data.dart |
| 301 | lib/pages/admin/admin_audit_logs_page.dart |

**Total : 23 fichiers > 300 lignes.** Les 4 plus gros (>600) sont les priorités de refactor (découpage en widgets/services), notamment `calories_page.dart` (UI + logique alimentaire mélangées) et `athlete_home_dashboard_view.dart`.

### 3.2 Images du projet

- **Aucun dossier `assets/` applicatif** et **aucune entrée `assets/` dans `pubspec.yaml`** : l'app ne bundle aucune image (seuls les icônes de plateformes : `macos/…/AppIcon` 101 KB max, `web/icons` 21 KB, `ios/…` 11 KB — standard Flutter, non problématiques).
- Les autres PNG listés proviennent de `build/` et `linux/windows/flutter/ephemeral/.plugin_symlinks/` (artefacts non versionnés, exemples de plugins).
- Médias réels du pipeline Phase 1 (dossier `data/`, non embarqués dans l'app) :
  - `data/raw/wger_exerciseinfo.json` : ~7,1 MB
  - `data/raw/ciqual_2025.xlsx` : ~1,5 MB
  - `data/processed/exercise_catalog.json` : ~1,6 MB
  - `data/processed/nutrition_catalog.json` : ~1,7 MB
  - `data/processed/anatomy_muscles.json` : ~10 KB
  - `data/raw/free_exercise_db.json` : ~1 MB
- **Conclusion performance images : rien d'optimisable aujourd'hui (pas d'images embarquées), mais aucun pipeline d'assets n'existe — à créer avec la Phase 2/3 (vidéos, miniatures, fallbacks 2D, glTF compressés).**

### 3.3 Listes sans pagination / lazy loading

**Points positifs :** ~28 usages de `ListView.builder` (lazy) dans lib/, y compris sur les grandes listes (utilisateurs admin, plats nutritionniste, coaches, chat, exercices, audit logs, teams).

**Problèmes identifiés (listes construites sans lazy loading) :**

1. `lib/pages/coach/assign_program_page.dart:51-54` — `ListView(children: athletes.map(…))` : tous les widgets athlètes construits d'un coup. À convertir en `ListView.builder`.
2. `lib/pages/progress/body_metrics_page.dart:85-88` — `ListView(children: _metrics.entries.map(…))` : construit toutes les métriques (volume borné, risque faible, mais pattern à corriger).
3. `lib/pages/diet/meal_plan_page.dart`, `meal_journal_page.dart`, `nutrition_tips_page.dart`, `progress_charts_page.dart`, `admin_role_management_page.dart` — `ListView(children: [ … ])` avec enfants statiques/peu nombreux : acceptable, risque faible.
4. **Anti-pattern dominant (plus impactant que les ListView non-lazy) : `ListView.builder` avec `shrinkWrap: true` + `NeverScrollableScrollPhysics` imbriqués dans des `SingleChildScrollView`** :
   - `lib/widgets/add_edit_workout_dialog.dart:199`
   - `lib/pages/workout/workout_detail_page.dart:122`
   - `lib/pages/profile/profile_page.dart:96`
   - `lib/pages/profile/athlete_profile_page.dart:36`
   - `lib/pages/athlete/athlete_home_dashboard_view.dart:38`
   - `lib/widgets/workout_card.dart:134`, `lib/pages/workout/workout_page.dart:228`
   Ces listes construisent tous leurs enfants (pas de virtualisation réelle en shrinkWrap) ; remplacer par `SliverList`/`CustomScrollView` ou `ListView` imbriqué avec `FlScrollBehavior`.
5. Nombreuses pages complètes en `SingleChildScrollView > Column` (30+ pages, ex. home, profile, workout summary, subscription, ramadan mode, recovery, muscle map) : acceptable pour contenu borné, mais chaque futur bloc dynamique (historique mesures, catalogues vidéos) devra utiliser un scroll view slivers.
6. `lib/pages/social/team_detail_page.dart:86` — `ListView.builder` avec `itemCount: 12` **hardcodé** (données fictives/membres simulés) : incohérence donnée réelle, à corriger (lié au constat "données statiques" de l'audit écrans).

### 3.4 Autres observations performance

- `lib/main.dart` (559 lignes) : toutes les routes dans `main.dart` avec `initialRoute` et MaterialPageRoute implicites — aucune erreur, mais fichier à découper lors de l'ajout des nouvelles routes IA/3D.
- SQLite local (sqflite) : requêtes paginées présentes côté `database_helper.getUsers` (`limit/offset`) — bon point.

---

## 4. SYNTHÈSE

| Indicateur | Valeur |
|---|---|
| flutter analyze | 0 erreur / 0 warning / 0 info — **No issues found** |
| flutter test | **66 passés / 0 échoués** |
| build apk --debug | **Réussi** (APK 232 MB généré, aucune erreur de compilation) |
| Clés API exposées dans code commité | **Non (0)** ; clés réelles seulement dans `.env` local |
| .env gitignoré | **Oui** (et jamais présent dans l'historique git) |
| Permissions Android | INTERNET seule ; **CAMERA, stockage, micro manquants** (bloquants Phase 5/6) |
| Permissions iOS | Aucune usage description ; **NSCameraUsageDescription manquante** (bloquant Phase 5) |
| Fichiers lib/ > 300 lignes | **23** (max : 709 lignes) |
| Images embarquées | Aucune (pas de dossier assets, pubspec sans assets) |
| Listes sans lazy loading | 2 réelles (assign_program, body_metrics) + 8 `shrinkWrap:true` imbriqués + 1 itemCount hardcodé (team_detail) |

### Risques de sécurité prioritaires
1. `JWT_SECRET` avec valeur par défaut faible en dur (`auth_service.dart:23`).
2. Edge Functions IA : `--no-verify-jwt` + CORS `*` → consommation de quota possible par des tiers.
3. Clé OpenRouter réelle dans `.env` local : à faire tourner (rotation) si déjà divulguée.

### Améliorations prioritaires (performance)
1. Découper les 4 fichiers > 600 lignes.
2. Corriger les listes non-lazy + anti-pattern `shrinkWrap:true`.
3. Créer le pipeline d'assets (images/vidéos compressées, glTF Draco) pour les Phases 2-3.
4. Ajouter les permissions caméra/photo Android + iOS avant Phase 5.
