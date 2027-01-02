# AI Automation Roadmap — Sport Energy

> Source de vérité de la progression. Toute reprise doit lire ce fichier + `AI_AUTOMATION_LOG.md`
> + `AI_AUTOMATION_REPORT.md` + `AI_AUTOMATION_BACKLOG.md`, puis vérifier l'état réel du dépôt
> (branche, `git status`, code, tests) avant de choisir une tâche.

## Contexte projet (figé)

- Mobile : Flutter / Dart (SDK `^3.9.2`), Provider, SQLite local, thème « Sport Energy ».
- Backend : Python / FastAPI (`backend/app`), Pydantic, JWT HS256 + refresh opaque en `refresh_sessions`.
- Base : MongoDB Atlas `sport_energy` (mêmes collections qu'Express pendant la transition).
- Accès données : PyMongo (`backend/app/db.py`). Express (`server/`) reste actif sur `:3000`
  comme API de secours jusqu'à validation propriétaire.
- Architecture : Flutter → FastAPI REST (`/api/...`) → MongoDB Atlas.

## Règles d'exécution

1. Une seule tâche logique par session. Vérifier avant d'implémenter, tester après.
2. Ne jamais écraser une fonctionnalité qui marche sans justification.
3. Aucun secret en clair, aucun commit de secret, aucune donnée de production modifiée.
4. Ne jamais fusionner directement dans `main`. Travailler sur branche dédiée + PR.
5. Les preuves (« tel. », « test », « smoke ») doivent correspondre à des exécutions réelles.

## État des phases

| Phase | Intitulé | État | Commentaire |
| --- | --- | --- | --- |
| P1 | Audit complet du projet | ✅ Terminé | `AUDIT_CURRENT_STATE.md`, `FEATURE_STATUS_MATRIX.md`, `MIGRATION_GAP_ANALYSIS.md`, `docs/audit/*`. |
| P2 | Architecture backend & API | ✅ Largement fait | FastAPI en parité Express (modules 1–9). Proxy de secours optionnel. |
| P3 | MongoDB Atlas & base | 🟡 Partiel | Base centrale OK ; index des chemins chauds déclarés (`app/indexes.py` + CLI, Session 02) ; **index manquants `athlete_assessments` + `password_resets` ajoutés (Session 12)** ; **script de migration SQLite→Mongo idempotent livré (Session 16, lot 1)** — reste le lot 2 (tables santé/repas, arbitrage de schéma) et l'exécution live ; **validation de schéma `$jsonSchema` livrée (Session 17 : `app/schemas.py` + CLI + 7 tests, `validationLevel=moderate`)** — reste l'exécution live (`--apply`, nécessite `MONGODB_URI`). |
| P4 | Auth & autorisation | ✅ Largement fait | Rotation refresh + détection réutilisation ; ownership `athlete_id`/`userId` ; stockage sécurisé du jeton client vérifié (`flutter_secure_storage` + `TokenStorage`). **Livraison e-mail câblée** (Session 19 : `app/mailer.py`, `MAIL_MODE`, jeton jamais journalisé). Reste : vérification d'e-mail. |
| P5 | Architecture & UI/UX Flutter | 🟡 En cours | Thème, dashboards par rôle présents ; `create_program_page` complété (vérifié Session 02) ; états vides des graphiques (R3) complétés Session 06. Reste : accessibilité. |
| P6 | Intégration Flutter ↔ FastAPI | ✅ Fait | URL de base configurable (`--dart-define`), contrats identiques. |
| P7 | Features & logique métier | 🟡 Partiel | CV squat/curl (MVP), analytics, bibliothèque 958 exercices. Moteur de programme adaptatif par règles livré (Session 04 : `program_service` + routeur `/api/athlete/program/*`) ; **branchement UI Flutter fait** (Session 05 : `athlete_program_page` + service + modèles + tests). Intégration média Pinterest finalisée en **métadonnées seules** (Session 09). |
| P8 | Tests automatisés & corrections | 🟡 En cours | **216 tests Flutter verts** (dernière mesure Session 09/10 ; Flutter absent du sandbox → non ré-exécuté) ; backend hors-ligne (mongomock) : **157 passés, 22 ignorés** (Session 19 : +11 `mailer`+`auth` ; Session 18 : +7 `schemas` ; Session 16 : +8 `migrate_sqlite_to_mongo` ; Session 14 : +7 `publications` ; Session 13 : +9 `meal-analysis` ; Session 11 : +18 `nutrition`+`health`). |
| P9 | Performance, sécurité, qualité | 🟡 Partiel | Limiteurs de débit, taille de corps, scan secrets CI. **Quotas IA journaliers par utilisateur + gestion normalisée des erreurs fournisseur** livrés (Session 08). Session 11 : routes **`/nutrition/*`** migrées ; Session 13 : **`/ai/meal-analysis`** ; Session 14 : **`/publications*`**. **Migration Express → FastAPI complète pour toutes les routes métier.** Reste : dict. KPI, accessibilité. |
| P10 | Intégration finale, doc, build | 🟡 Doc livrée | **Documentation de livraison créée (Session 12)** : `ARCHITECTURE.md`, `API_DOCUMENTATION.md`, `DATABASE_DOCUMENTATION.md`, `DEPLOYMENT_GUIDE.md`, `TEST_REPORT.md`, `PROJECT_COMPLETION_REPORT.md`, `server/env.example`. Reste : release signing, observabilité, vérif. build APK/Web finale. |

## File de tâches (ordre de priorité)

1. **P8 — Mode test hors-ligne backend** ✅ (fait : harness `mongomock`).
2. **P7/P5 — Compléter `lib/pages/coach/create_program_page.dart`** ✅ (vérifié Session 02 : implémenté + test).
3. **P4 — Persistance de session Flutter** (`flutter_secure_storage`) ✅ (vérifié Session 02 : déjà câblé).
4. **P3 — Index MongoDB chemins chauds** ✅ (fait Session 02 : `app/indexes.py` + CLI). **Validation de schéma `$jsonSchema`** ✅ (fait Session 17 : `app/schemas.py` + `scripts/ensure_validators_cli.py` + 7 tests hors-ligne, `validationLevel=moderate`, aucun document modifié). Reste : exécution **live** (`--apply`, nécessite `MONGODB_URI`) et script de migration SQLite→Mongo (lot 1 ✅ Session 16, lot 2 en attente).
5. **P9 — Quotas IA par utilisateur** ✅ (fait Session 08 : migration additive `/ai/ask`, compteur journalier `ai_usage` par utilisateur + repli IP, `ai_provider` normalisé, repli déterministe explicite, 11 tests).
6. **P7 — Moteur de programme adaptatif par règles** ✅ (fait Session 04 : `program_service` déterministe + routeur `/api/athlete/program/*`, 4 tests). **Branchement UI Flutter fait** (Session 05 : page à 4 onglets + service + modèles + 17 tests).
7. **P10 — Vérification finale de build** (analyse, tests, build web/APK).
8. **P8 — Stabilité de la suite de tests** ✅ (fait Session 03 : dé-flake du test média « resume positions »).
9. **P5/R3 — États vides & erreurs des graphiques** ✅ (fait Session 06 : audit `lib/widgets/charts` + état vide explicite sur `BiRadarProfileChart`, 4 tests `bi_charts_test.dart`).
10. **P9/B4 — Migration du premier endpoint `/ai/*` Express → FastAPI** ✅ (fait Session 07 : `POST /api/ai/calories` déterministe CIQUAL, contrat Express identique, 5 tests).
11. **P9/B4 — Quotas IA par utilisateur + gestion des erreurs fournisseur** ✅ (fait Session 08 : `POST /api/ai/ask` migré, `ai_usage` journalier, `ai_provider`, 11 tests).
12. **P7 — Finalisation Media Library Pinterest** ✅ (fait Session 09 : modes d'intégration autorisés, métadonnées uniquement ; `dry_run` transmis + contrat de rapport corrigé, 5 tests). Reste : import live (droits + identifiants externes).
13. **P3/P9 — Vérification complète MongoDB + Backblaze B2** (à faire : nécessite accès externes).
14. **P10/P3 — Préparation des tests locaux sur téléphone Android (ADB)** ✅ (fait Session 10 : scripts locaux alignés sur FastAPI `:8000` + option `adb reverse`, procédure `docs/ANDROID_DEVICE_TESTING.md` actualisée pour `version_cloud`). Reste : exécution sur un poste local (`adb` absent en sandbox).
15. **P9/B4 + P2 — Migration `/nutrition/*` vers FastAPI + diagnostic MongoDB** ✅ (fait Session 11 : `POST /api/nutrition/search` (ciqual + openfoodfacts) et `GET /api/nutrition/barcode/{barcode}`, contrat Express identique, 16 tests ; `/api/health` enrichi `uriConfigured`/`hint` sans fuite + 2 tests ; diagnostic complet dans `docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md`). Reste B4 : `/ai/meal-analysis` (fournisseur vision).
16. **P10 + P3 — Livraison doc + index manquants + modèle de config** ✅ (fait Session 12 : `ARCHITECTURE.md`, `API_DOCUMENTATION.md`, `DATABASE_DOCUMENTATION.md`, `DEPLOYMENT_GUIDE.md`, `TEST_REPORT.md`, `PROJECT_COMPLETION_REPORT.md`, `server/env.example` ; index `athlete_assessments` + `password_resets` ajoutés à `app/indexes.py` ; `README.md` corrigé ; commit `5c72e8e` poussé).
17. **P9/B4 — Migration `/ai/meal-analysis` (vision repas) vers FastAPI** ✅ (fait Session 13 : port de `mealPhotoAnalysis` dans `ai_service.py` + route `POST /api/ai/meal-analysis`, contrat Express identique (400/413/503/422/502), sanitisation fidèle, 9 tests). **Migration IA Express → FastAPI désormais complète.**
18. **P9/P2 — Migration `/publications*` (flux social) vers FastAPI** ✅ (fait Session 14 : `publication_service.py` + `routers/publications.py` (liste, création, likes, commentaires, suppression), contrat Express identique (400/401/403/404, `ObjectId.isValid` → 400), 7 tests). **Plus aucune route métier Express résiduelle** ; le proxy ne sert que de filet de sécurité optionnel.
19. **P3/B6 — Migration SQLite→Mongo idempotente (lot 1)** ✅ (fait Session 16 : `backend/scripts/migrate_sqlite_to_mongo.py` — simulation par défaut, `--apply` requis, **upsert uniquement**, aucun `delete`, marqueurs `migrationBatchId`/`migratedAt`, rapport de comptage + `sha256` source — + `backend/tests/test_migrate_sqlite_to_mongo.py`, 8 tests hors-ligne). Lot 1 : `training_programs`, `coach_athletes`, `coach_notes`, `program_assignments`, `completed_sessions_local`→`sessions`, `water_tracking`, `teams`, `body_measurements`. **Reste : lot 2** (tables santé/repas : arbitrage de schéma + consentement requis, signalées par le script) et exécution **live** (poste propriétaire, `MONGODB_URI`).
20. **P3 — Validation de schéma MongoDB `$jsonSchema`** ✅ (fait Session 18 : `backend/app/schemas.py` (`users`, `refresh_sessions`, `password_resets`, `ai_usage`) + CLI `ensure_validators_cli.py` (`--dry-run`/`--apply`, jamais automatique) + 7 tests). Additif/non destructif (`collMod`/`create_collection`, `validationLevel="moderate"`). Reste : exécution **live** `--apply` (`MONGODB_URI`).
21. **P4/P9 — Livraison e-mail transactionnelle (R2)** ✅ (fait Session 19 : `backend/app/mailer.py` — `MAIL_MODE` auto/smtp/outbox/disabled, SMTP seulement si `SMTP_HOST` fourni — câblé sur `POST /api/auth/forgot-password` ; jeton jamais journalisé ni renvoyé ; 11 tests hors-ligne). **Reste : fournir `SMTP_*` + `APP_BASE_URL`** (non bloquant).

## Blocages connus (environnement)

- **MongoDB Atlas** : l'ancien cluster était inexistant → remplacé par un cluster
  M0 `cluster0.0b9jyoz` (TLS validé, `tlsAllowInvalidCertificates=False`). Reste à
  mettre à jour `MONGODB_URI` dans `server/.env`. En attendant, l'intégration
  backend tourne en mode `SPORT_ENERGY_TEST_MODE=mock`.
  - **Écart tests / `/api/health`** : normal — les tests utilisent `mongomock`
    (aucune connexion réseau) alors que `/api/health` interroge la base réelle.
    `server/.env` est **absent en sandbox** → `/api/health` renvoie 503
    (`RuntimeError`). Voir `docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md` (Session 11).
- **Serveurs Express/FastAPI non lancés** → tests de parité ignorés (`skip`).
- **OpenRouter** : crédits épuisés → fonctionnalités IA en repli local déterministe.
- **Flutter / Dart absents du sandbox** (Session 11) → `flutter analyze` /
  `flutter test` **non exécutables** ici ; à relancer dans un environnement doté
  du SDK. Les modifications de Session 11 sont 100 % Python (aucun fichier Dart).
