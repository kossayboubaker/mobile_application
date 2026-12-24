# AUDIT_CURRENT_STATE — Sport Energy (Phase 0)

**Date d'audit :** 2026-12-24
**Mode :** lecture seule — aucun code, dépendance, asset, base ni configuration modifiés
**Branche observée :** `phase/complete-remaining-work` — HEAD `e89ba8e` (« correction de quelque feautures et senario »)
**Documents de référence :** `SPORT_ENERGY_MASTER_SPEC.md` (v2.0), `PROMPT_IDE_SPORT_ENERGY.md`
**Méthode :** inspection directe du dépôt + commandes réelles exécutées le 2026-12-24. Les rapports antérieurs (`AUDIT_V2.md`, `PHASE*_REPORT.md`, `docs/reports/*`) ont été lus mais **ne sont pas considérés comme preuve** : plusieurs sont obsolètes (voir §7).

---

## 1. Résumé exécutif

1. **Le socle technique est sain et vérifié** : `flutter analyze` → 0 problème, `flutter test` → 136/136, `flutter build apk --debug` → OK, API `GET /api/health` → `ok:true, dbConnected:true`.
2. **L'architecture réelle diffère de la cible du cahier des charges** :
   - Réel : **Flutter + SQLite local (v13) + API Node.js/Express (`server/`) + MongoDB Atlas**.
   - Cible demandée : Flutter + **Python FastAPI** + MongoDB Atlas.
   - **Aucun code FastAPI n'existe** dans le dépôt (aucun `requirements.txt`, `pyproject.toml`, `main.py`, `app.py`, routeur Python). Python n'est utilisé que pour les scripts hors-ligne de données/ML (`scripts/`).
   - **Supabase a été retiré** du code Flutter/Node (aucune référence dans `lib/`, `server/src/`). Il reste un `.env` racine obsolète (ignoré par Git) et des traces dans `.agents/` et `.vscode/settings.json`.
3. **La base MongoDB Atlas est opérationnelle et seedée** (compteurs `/api/health`) : `exercises` 958, `foods` 3554, `videos` 120, `feature_content` 1039, `users` 10, `publications` 0.
4. **Les parcours par rôle existent et ont été testés sur téléphone réel** (Infinix HOT 20, Android) les 2026-12-23/24 : athlète (séance, CV pose ML Kit, IA Ask Me Gym, analyse repas CIQUAL sourcée, exercices/vidéos, profil/stats), coach (programmes + sélecteur bibliothèque + création), nutritionniste (dashboard BI, plats), docteur (dashboard BI, rapports douleur), admin (utilisateurs, dashboards). Détail dans `FEATURE_STATUS_MATRIX.md`.
5. **Points bloquants/risques majeurs identifiés** (détail `SECURITY_AUDIT.md`) :
   - **P0** : endpoints `/api/sessions`, `/api/meals`, `/api/water` acceptent un `userId`/`athleteId` arbitraire sans authentification ni contrôle de propriété (IDOR sur données de santé).
   - **P0** : `server/node_modules/` est **versionné dans Git** (1 337 fichiers suivis sur 1 803) ;
   - **P1** : CORS `*`, pas de rate-limit sur `/api/auth/*`, secret JWT de repli faible, jeton de réinitialisation imprimé en console hors production (pas d'envoi e-mail), `/media/processed` expose le modèle ML publiquement, comptes démo avec mot de passe par défaut dans la base.
   - **P1** : jeton d'authentification Flutter conservé **uniquement en mémoire** (`MongoApiService._token`), pas de `flutter_secure_storage`.
   - **P2** : `OpenRouter` configuré mais renvoie HTTP 402 (crédits insuffisants) → l'IA cloud bascule en fallback local déterministe ; fonctionnalités partielles en conséquence.
6. **Écarts produit vs cahier des charges** (détail `MIGRATION_GAP_ANALYSIS.md`) : pas de FastAPI, pas de modèle 3D GLB anatomique, ML de progression 6/12 mois absent, planning/notifications/SSE/SMTP/n8n absents, paiement simulé, pas de rendez-vous/compétitions, pas de consentements structurés, pas de rôles/permissions serveur granulaires.

---

## 2. Environnement et commandes exécutées (sorties réelles)

| Élément | Valeur observée |
|---|---|
| OS / shell | Windows 10.0.26300, Git Bash |
| Flutter | 3.50.1 stable (2026-11-18) |
| Dart (contrainte pubspec) | `sdk: ^3.9.2` |
| Node.js | v20.19.2 (requis `>=20` par `server/package.json`) |
| Python | 3.13.4 / 3.11.9 |
| Appareil test | Infinix HOT 20, ADB `09725372AV003261`, résolution 720×1640 |
| API | `http://192.168.1.116:3000` (PC Wi-Fi), `npm start` dans `server/` |

### 2.1 `flutter analyze`
```
Analyzing mobile_application...
No issues found! (ran in 18.2s)
```

### 2.2 `flutter test`
```
00:09 +136: All tests passed!
```
41 fichiers de test dans `test/` (modèles, providers, services, widgets, utils, thème).

### 2.3 `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:3000`
```
Running Gradle task 'assembleDebug'... 27.6s
√ Built build\app\outputs\flutter-apk\app-debug.apk
```

### 2.4 API `GET /api/health` (serveur relancé pour l'audit)
```json
{"ok":true,"dbConnected":true,"service":"sport-energy-mongo-api","database":"sport_energy",
 "collections":{"exercises":958,"foods":3554,"videos":120,"publications":0,"users":10,"featureContent":1039},
 "ai":{"provider":"openrouter","configured":true,"model":"openai/gpt-4o-mini"},
 "ml":{"available":true,"model":"random_forest","labels":["arms","back","chest","legs","shoulders","strength"],...}}
```

### 2.5 Scan de secrets
```
python scripts/check_secrets.py   → exit 0 (seules occurrences : documentation/code de server/node_modules, valeurs expurgées)
```
CI : `.github/workflows/secret-scan.yml` exécute ce script + ses tests unitaires sur chaque push/PR.

### 2.6 Test backend `npm run smoke`
Non ré-exécuté pendant la Phase 0 afin de respecter le caractère strictement lecture seule de la base (le smoke test crée puis supprime un utilisateur). Dernière exécution connue : **32/32 réussis** (session du 2026-12-23, avant cet audit). À rejouer en début de Phase 1/2.

### 2.7 Test CI Python hors-ligne
Non ré-exécutés pendant cet audit (hors périmètre lecture seule) ; les scripts et tests existent dans `scripts/` (voir `DATA_INVENTORY.md`).

---

## 3. Architecture réelle constatée

```
Flutter (Android/iOS/Web/Desktop)
  ├── UI par rôle : lib/pages/{auth,athlete,coach,nutritionist,doctor,admin,diet,workout,progress,social,ai,profile}
  ├── Provider (6 providers) + RouteGuard + AppRoutes (routes nommées dans lib/main.dart)
  ├── SQLite local v13 (lib/services/database_helper.dart + database_migrations.dart, 17 tables)
  │     ├── utilisateurs locaux, workouts/exercices, programmes, assignations, équipe
  │     ├── mesures corporelles, séances terminées (local + sync), eau, repas
  │     └── feedback RPE/douleur, pose_sessions, meal_analyses
  ├── MongoDB Atlas via lib/services/mongo_api_service.dart (HTTP + JWT Bearer en mémoire)
  │     ├── auth, users admin, directory, publications, sessions, meals, water
  │     ├── exercices/vidéos/contenus (repositories), nutrition (CIQUAL/Open Food Facts), IA
  │     └── media statiques servis par Express (/media/videos, /media/processed)
  ├── Caméra + ML Kit Pose natif (android/app/src/main/kotlin/.../MainActivity.kt, canal sport_energy/camera_pose)
  ├── 3D : SportAnatomy3DCanvas (rendu 2.5D projeté procédural), model_viewer_plus (sans asset GLB), WebView Three.js
  └── vidéo : video_player
```

### 3.1 Backend réel (`server/`)
- Express 4.21 + driver `mongodb` 6.12, bcryptjs, jsonwebtoken 9, cors, dotenv.
- Fichiers : `server.js` (app + statiques), `routes.js` (toutes les routes `/api/*`), `auth.js` (JWT + `requireAuth`/`requireRole`), `db.js` (connexion + index), `config.js`, `ai.js` (RAG local, OpenRouter, nutrition, photo repas, code-barres), `seed.js`, `smoke_test.js`.
- **Aucun FastAPI / Pydantic / PyMongo** dans le dépôt.
- **CORS** : `app.use(cors())` (toutes origines).
- **Statiques publics** : `/media/videos` → `data/raw/videos`, `/media/processed` → `data/processed`.
- **Secrets** : `server/.env` (ignoré par Git) ; clés nécessaires : `MONGODB_URI`, `MONGODB_DB`, `JWT_SECRET`, `ADMIN_EMAIL`, `ADMIN_PASSWORD`, `OPENROUTER_API_KEY`, `OPENROUTER_MODEL`, `OPENROUTER_VISION_MODEL`, `PUBLIC_BASE_URL`, `PORT`.

### 3.2 Frontend (`lib/`, 151 fichiers Dart ; `test/`, 41 fichiers)
- **Rôles** : `Athlete`, `Coach`, `Nutritionniste`, `Doctor`, `Administrator`/`Admin`/`Superuser` (+ rôles assignables API : `Physiotherapist`, `Club Manager`, `Manager`). Rôles normalisés côté serveur (`auth.js`, `routes.js`).
- **Navigation** : `lib/main.dart` déclare ~50 routes nommées ; `RouteGuard` protège les routes admin/coach/nutritionniste/doctor ; `AppRoutes` centralise les constantes.
- **Caméra / CV** : `camera` 0.12.2 + ML Kit pose-detection `18.0.0-beta5` côté Android ; `PoseAnalysisPage` + `PoseAnalysisEngine` (squat, curl) + `CameraPoseValidationService`.
- **Providers** : `auth_provider`, `athlete_dashboard_provider`, `admin_dashboard_provider`, `coach_program_provider`, `coach_team_provider`, `subscription_provider`.
- **Modèles** : 15 fichiers (`utilisateur`, `exercise`, `workout`, `meal`, `diet`, `body_measurement`, `meal_analysis`, `publication`, `subscription`, `training_program`, `campaign_poster`, `feature_content`, `audit_log`, `exercise_media`).
- **Données embarquées** : `lib/data/dishes_data.dart`, `tunisian_dishes_data.dart`, `assets/data/exercise_catalog.json`.
- **i18n** : interface majoritairement en français, pas de framework i18n.

### 3.3 Configuration
- Racine : `.env` **obsolète** (clés `SUPABASE_*` + `OPENROUTER_API_KEY`, ignoré par `.gitignore`, non utilisé par le code actuel) ; `.env.example` racine parle encore de Supabase.
- `server/.env.example` : à jour pour MongoDB/OpenRouter.
- Android : `CAMERA`, `INTERNET` ; `usesCleartextTraffic=true` uniquement dans `android/app/src/debug/AndroidManifest.xml`. Label app = `projetmobile`.
- iOS : `Info.plist` n'a **pas** `NSCameraUsageDescription` (la caméra planterait sur iOS).
- `pubspec.yaml` : pas de `flutter_secure_storage`, pas de `firebase_*`/FCM, pas de SMTP.

---

## 4. État des fonctionnalités (synthèse)

Voir `FEATURE_STATUS_MATRIX.md` pour la matrice complète (rôle, fichiers, route, source de données, statut, preuve, tests, prochaine action). Synthèse par domaine :

| Domaine | État global | Commentaire |
|---|---|---|
| Auth locale + API JWT | **working** | Login/register/logout, rôles, RouteGuard ; reset password sans e-mail (**partial**) |
| Athlète : tableau de bord, séances, progression, profil | **working** | Vérifié téléphone ; stats issues SQLite/Mongo |
| Catalogue exercices (958) + vidéos (120) | **working** | Vidéos wger CC-BY-SA 4.0 servies par Express ; lecteur in-app OK |
| Computer Vision (squat, curl) | **working (MVP)** | ML Kit natif + comptage auto + repli manuel ; validation avec personne réelle non testée ; push-up/shoulder press absents |
| IA Ask Me Gym | **partial** | RAG local sourcé fonctionnel ; LLM OpenRouter indisponible (HTTP 402, crédits) |
| Nutrition (CIQUAL, analyse repas, code-barres) | **working / partial** | Flux manuel sourcé CIQUAL vérifié ; analyse photo cloud bloquée (402) ; OFF via API |
| Coach (programmes, équipe, assignation) | **working** | Création programme + sélecteur bibliothèque vérifié ; page `/coach/create_program` contient 2 TODO (doublon partiel) |
| Nutritionniste | **working** | Dashboard BI, plats, assignation (vérifié sessions précédentes) |
| Docteur | **working** | Dashboard BI + rapports douleur |
| Admin | **working** | Utilisateurs, rôles, programmes, audit, statut backend, réglages |
| 3D / anatomie | **partial** | Canvas 3D projeté procédural interactif ; **aucun modèle GLB** ni mesh musculaire nommé |
| ML vidéo (classifieur catégories) | **partial / research** | Random Forest, test clips accuracy 36,4 % (macro-F1 35,4 %) ; baseline mouvement seul 59,1 % → non fiable pour décision produit |
| Social (publications, équipes, défis, chat) | **working / partial** | Publications API + page ; équipes SQLite ; défis/chat à confirmer |
| Abonnement / paiement | **demo** | `PaymentService` simulateur explicite `[DEMO]` |
| Planning, absence, SSE, push, SMTP, n8n | **missing** | Non implémenté |
| Projections ML 6/12 mois | **missing** | Non implémenté |
| Compétitions / rendez-vous | **missing** | Non implémenté |

---

## 5. Qualité du code et signaux

- `flutter analyze` : 0 issue (18,2 s).
- `flutter test` : 136 tests verts (41 fichiers) ; bonne couverture modèles/services/widgets critiques, pas de tests d'intégration réels réseau/Mongo.
- TODO/FIXME restants dans `lib/` : 2 uniquement, dans `lib/pages/coach/create_program_page.dart:78,93` (« Select exercises from library (TODO implement) », « Schedule exercises (TODO) »).
- Codes de démonstration explicitement marqués `[DEMO]` (`payment_service.dart`, `subscription_page.dart`) — correct vis-à-vis de la règle « ne pas masquer une démo ».
- Doublons/legacy : `lib/services/groq_service.dart` est un simple wrapper de compatibilité (plus appelé par l'app, seulement par un test) ; `lib/pages/exercise_detail_page.dart` (racine) coexiste avec `lib/pages/workout/exercice_detail_page.dart`.
- `server/node_modules/` suivi par Git (1 337 fichiers) — pollution dépôt et CI.
- Données lourdes : `data/raw/videos` ≈ 1,08 Go (ignoré Git), `data/raw/*` ignoré sauf `sources_manifest.json` ; `data/processed/*` suivi (y compris modèle `exercise_classifier.joblib` 2,5 Mo).

---

## 6. Sécurité — synthèse (voir `SECURITY_AUDIT.md`)

- Bon : secrets uniquement dans `server/.env` ignoré ; clés IA jamais dans Flutter ; `check_secrets.py` + CI ; mots de passe bcrypt (serveur) et bcrypt salé côté local avec migration SHA-256 legacy ; garde-fou médical sur `/api/ai/ask` ; permissions caméra Android déclarées ; consentement caméra/photo dans l'UI ; scan de secrets propre hors node_modules.
- Risques : IDOR endpoints santé (P0), `node_modules` versionné (P0), CORS `*` (P1), pas de rate-limit auth (P1), secret JWT de repli (P1), reset token dans les logs (P1), `/media/processed` public (P1), token non persisté/secure storage (P1), comptes démo mot de passe par défaut (P1), HTTP en clair hors debug (P1 prod), `.env` racine obsolète (P2), pas de `NSCameraUsageDescription` (P2), label app `projetmobile` (P3).

---

## 7. Contradictions avec les documents antérieurs

| Document | Affirmation obsolète | Réalité vérifiée le 2026-12-24 |
|---|---|---|
| `AUDIT_V2.md` | 66 tests, Supabase Edge Functions, pas de video_player/camera/fl_chart, 3D = Astronaut démo | 136 tests, Supabase retiré, video_player/camera/fl_chart/ML Kit présents, canvas anatomique procédural |
| `README.md` | « pipeline CV/ML » décrit, `.env.example` Supabase | À jour sur MongoDB, mais ne mentionne ni CV ML Kit natif, ni le fait qu'il n'y a pas de FastAPI |
| `PHASE5_MONGODB_CV_ML_REPORT.md` | 26/26 smoke, 1035 feature_content | 32/32 smoke (2026-12-23), 1039 feature_content (compteur `/api/health`) |
| `SPORT_ENERGY_MASTER_SPEC.md` §0.2 | « SQLite v11, Supabase, 85 tests » | SQLite v13, SQLite = cache local seulement, Supabase absent, 136 tests |
| `SECURITY_FOUNDATION_REPORT.md` | « 130 tests », « sync Supabase » | 136 tests ; sync passe par `MongoApiService` |
| `.env.example` racine | Supabase | Obsolète (le backend actif est `server/`) |

---

## 8. Priorisation P0/P1/P2/P3 issue de l'audit

**P0 (sécurité / perte de données)**
1. Corriger l'IDOR sur `/api/sessions`, `/api/meals`, `/api/water` (auth obligatoire + propriété + rôles autorisés).
2. Retirer `server/node_modules/` du suivi Git (ajouter `node_modules/` au `.gitignore`, `git rm -r --cached`, régénérer via `npm ci`).

**P1 (blocages fonctionnels / sécurité)**
3. CORS restreint, `helmet`, rate-limit sur `/api/auth/*` et `/api/users/*`.
4. Supprimer le secret JWT de repli (échec au démarrage si absent) ; réduire la durée des tokens ou ajouter refresh.
5. Ne plus imprimer le jeton de reset en console ; brancher un envoi e-mail (SMTP) ou flux sécurisé.
6. Protéger `/media/processed` (ou déplacer le modèle hors de la racine statique).
7. Persister le jeton Flutter dans `flutter_secure_storage` (ou documenter la session éphémère).
8. Créer un vrai flux d'envoi e-mail mot de passe oublié ; compléter `create_program_page.dart` (2 TODO) ou le retirer du routage.
9. Valider OpenRouter (crédits) ou assumer le mode local ; vérifier les consentements photo/caméra.

**P2 (architecture / performance)**
10. Trancher la cible backend : soit **FastAPI** conforme au cahier des charges (Phase 2), soit acter l'écart et adapter la spec. Aujourd'hui : Express/MongoDB.
11. Modèle 3D anatomique GLB + mapping muscles/exercices ; lisibilité des vidéos et sous-titres.
12. Consentements structurés, audit logs serveur, export/suppression de compte.
13. Nettoyage legacy : `.env` racine, `groq_service.dart`, `exercise_detail_page.dart` doublon, label Android.
14. Améliorer le ML (accuracy insuffisante) ou le cantonner au research-only.
15. Ajouter `NSCameraUsageDescription` si iOS est ciblé.

**P3 (améliorations)**
16. i18n éventuelle, accessibilité, cache hors-ligne des vidéos (droits), documentation API OpenAPI, tests d'intégration.

---

## 9. Ce qui n'a pas été audité / limites

- Aucun test réel multi-utilisateurs simultanés ni test de charge.
- Aucune vérification juridique des licences (voir `docs/data/DATASET_SOURCE_REGISTER.md` — statuts « pending legal review » conservés).
- Le comportement OpenRouter 402 est issu de la session précédente, non re-testé ici pour éviter toute consommation/écriture.
- Les parcours marqués « vérifié téléphone » l'ont été dans les sessions 2026-12-23/24 sur un seul appareil Android.
- `npm run smoke` non rejoué (voir §2.6).
