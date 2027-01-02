# AI Automation Backlog — Sport Energy

Liste dynamique des exigences du propriétaire, changements de priorité, bugs, améliorations
et nouvelles exigences techniques. Le propriétaire peut ajouter / retirer / reprioriser à tout
moment ; toute reprise lit ce fichier en premier.

Statuts : `à faire` · `en cours` · `fait` · `bloqué` · `à décider (propriétaire)`.

---

## 1. Demandes propriétaire (cette session)

_Aucune nouvelle demande explicite fournie. Les sessions suivantes complètent cette section._

## 2. Prioritaires (issus des audits)

| # | Exigence | Phase | Statut | Notes |
| --- | --- | --- | --- | --- |
| B1 | Mode de test backend hors-ligne (mongomock) | P8 | fait | Session 001. 54 passés / 0 échec. |
| B2 | Compléter `create_program_page.dart` (2 TODO) | P5/P7 | fait | Implémenté (sélection exercices + planning). Vérifié Session 02 : aucun `TODO` restant, `test/widgets/create_program_page_test.dart` présent. |
| B3 | Persistance sécurisée du refresh token Flutter (`flutter_secure_storage`) | P4 | fait | Vérifié Session 02 : `token_storage.dart` câblé via `MongoApiService`/`AuthService`, `flutter_secure_storage ^11.2.0`. |
| B4 | Quotas IA par utilisateur + cache + feedback | P9 | fait | Session 07 : `POST /api/ai/calories` migré (déterministe CIQUAL, contrat identique Express + limiteur 30 req/min). Session 08 : `POST /api/ai/ask` migré (RAG + garde-fou médical + repli déterministe) ; **quotas IA journaliers** (`ai_usage`, par utilisateur authentifié + repli IP, `429`/`Retry-After`) ; **gestion normalisée des erreurs fournisseur** (`ai_provider`, `AiProviderError`) ; 11 tests. Session 11 : **`/nutrition/*` migrés** (`POST /api/nutrition/search` ciqual + openfoodfacts, `GET /api/nutrition/barcode/{barcode}`, contrat Express identique, limiteur seul, 16 tests). Session 13 : **`POST /api/ai/meal-analysis` migré** (vision repas, contrat Express identique 400/413/503/422/502, sanitisation fidèle, 9 tests). **Migration IA Express → FastAPI complète.** |
| B12 | Flux social `/publications*` servi nativement par FastAPI | P2/P9 | fait | Session 14 : `backend/app/services/publication_service.py` + `backend/app/routers/publications.py` (liste paginée/filtres, création, likes, commentaires, suppression auteur/admin) — contrat Express identique (`ObjectId.isValid` → 400, 401/403/404), 7 tests. Plus aucune route métier Express résiduelle. |
| B5 | Flutter : blocage/alerte seuils IMC pour < 18 ans | P7 | à faire | Backend neutralisé (IMC non interprété < 18 ans) ; à valider côté produit. |
| B6 | Migration SQLite→Mongo idempotente (mesures, séances, eau) | P3 | fait (lot 1) | Session 16 : script `backend/scripts/migrate_sqlite_to_mongo.py` (simulation par défaut, `--apply` requis, upsert uniquement, aucun delete) + 8 tests hors-ligne. Lot 1 : `training_programs`, `coach_athletes`, `coach_notes`, `program_assignments`, `completed_sessions_local`→`sessions`, `water_tracking`, `teams`, `body_measurements`. **Lot 2 à faire** (schéma non arbitré + consentement santé) : `meals`, `meal_assignments`, `pain_reports`, `rpe_sessions`, `pose_sessions`, `meal_analyses`. Reste : exécution **live** (poste propriétaire, `MONGODB_URI`). |
| B7 | Tests de parité live en CI (serveurs Express+FastAPI) | P8/P10 | bloqué | Nécessite services lancés + Atlas. |
| B8 | Dictionnaire KPI (formule/source/limites) | P9/P10 | à faire | Audit BI. |
| B9 | Moteur de programme adaptatif par règles (déterministe) | P7 | fait | Session 04 : `backend/app/athlete/program_service.py` (génération déterministe + explication + validation humaine + versionning) + routeur `backend/app/routers/athlete_programs.py` + index `training_programs` + 4 tests. Session 05 : **branchement UI Flutter** (`athlete_program_page.dart` 4 onglets, `athlete_program_service.dart`, `athlete_program.dart`, route + point d'entrée dashboard, 17 tests). |
| B10 | Consolidation des index MongoDB (chemins chauds) | P3/P9 | fait | Session 02 : `app/indexes.py` + `scripts/ensure_indexes_cli.py` (additif, idempotent, non destructif) + 4 tests. Session 12 : index manquants ajoutés — `athlete_assessments` (`user_assessments_recent`) et `password_resets` (`password_reset_token`). Reste : appliquer en live (`--apply`). |
| B11 | Media Library Pinterest — import métadonnées seules + dry-run (modes autorisés) | P7 | fait | Session 09 : `dry_run` désormais transmis (`postJson` + query), contrat de rapport corrigé (`pendingPermissions`/`authorizedCandidates`) et **sourcé unique** (`pinterestImportMetrics`), 5 tests. Reste : import live (droits vérifiés + identifiants externes). |

## 3. Bugs / risques connus

| # | Description | Gravité | Statut |
| --- | --- | --- | --- |
| R1 | Propriété serveur sur écritures santé (IDOR) | haute | vérifié (mitigé) | Session 02 : ownership `athlete_id`/`userId` appliqué dans tous les services athlète (`profile`, `measurements`, `goals`, `activity`, `cv/history`, `health_data`) + tests d'isolation existants (`test_athlete_*_api.py`, `test_cv_api.py`, `test_health_data_api.py`). |
| R2 | Envoi e-mail mot de passe oublié (jeton jamais journalisé) | moyenne | fait (envoi réel à configurer) | Session 19 : `backend/app/mailer.py` (SMTP / outbox mémoire / désactivé, `MAIL_MODE`) câblé sur `POST /api/auth/forgot-password` ; jeton jamais journalisé ni renvoyé ; 11 tests hors-ligne. Reste : fournir `SMTP_*` + `APP_BASE_URL` pour l'envoi réel (non bloquant). |
| R3 | Rebond graphiques si données insuffisantes | faible | corrigé | Session 06 : audit de `lib/widgets/charts` — `BiRadarProfileChart` renvoyait un `SizedBox.shrink()` invisible quand les données étaient insuffisantes → remplacé par un état vide explicite (`emptyMessage` configurable, cohérent avec les autres graphiques). 4 tests `bi_charts_test.dart`. |
| R4 | Test Flutter instable : `media_cache_service_test` (« persiste et recharge la position de reprise ») | faible | corrigé | Session 03 : persistance « fire-and-forget » (`unawaited`) contre délai fixe 80 ms → remplacé par une attente bornée déterministe (sondage `resume.json`). `flutter test` complet : 193/193. |
| R5 | Import Pinterest : `dry_run` ignoré côté client + clés de rapport erronées (`permissionRequired`/`authorized` au lieu de `pendingPermissions`/`authorizedCandidates`) | faible | corrigé | Session 09 : `dry_run` transmis en paramètre de requête ; contrat de rapport sourcé unique et conforme à la réponse FastAPI. 5 tests `media_pinterest_contract_test.dart`. |

## 4. Améliorations non bloquantes

- Historique CV : file de synchronisation hors-ligne + export CSV/PDF.
- Anatomie 3D : enrichir le modèle + liens vers fiches d'exercices.
- Accessibilité : tailles de texte dynamiques, contrastes des graphiques.
- Vidéos : sous-titres / descriptions localisées.

## 5. Journal des changements de priorité

- 2026-12-26 : priorisation de B1 (débloquer les tests) — réalisée.
- 2026-12-26 (Session 02) : B2/B3/R1 vérifiés (déjà implémentés et couverts) ; B10 (index MongoDB) réalisé.
- 2026-12-26 (Session 03) : stabilité de la suite Flutter — dé-flake du test média « resume positions » (R4) ; `flutter test` 193/193.
- 2026-12-26 (Session 04) : B9 (moteur de programme adaptatif par règles) réalisé — backend déterministe, versionné, testé ; baseline backend 61 passés / 22 ignorés.
- 2026-12-26 (Session 05) : B9 complété côté **Flutter** — écrans `/api/athlete/program/*` (aperçu non persisté, activation versionnée, historique, adaptation indicative `autoApplied=False`) ; `flutter test` 210/210. Priorité suivante confirmée : R3 (états vides graphiques) puis B4 (migration `/ai/*` → FastAPI).
- 2026-12-26 (Session 06) : R3 corrigé — état vide explicite pour `BiRadarProfileChart` ; `flutter test` 211/211.
- 2026-12-26 (Session 07) : B4 entamé — `POST /api/ai/calories` migré vers FastAPI (déterministe CIQUAL, contrat Express identique) ; backend 66 passés / 22 ignorés.
- 2026-12-26 (Session 08) : B4 complété — `POST /api/ai/ask` migré (RAG + garde-fou + repli déterministe) ; **quotas IA journaliers** (`ai_usage`, utilisateur + repli IP, `429`/`Retry-After`) et **erreurs fournisseur normalisées** (`ai_provider`) ; backend **77 passés / 22 ignorés**, 11 tests ajoutés. Prochaine priorité : finalisation Media Library Pinterest, puis vérification MongoDB/B2 et tests ADB Android.
- 2026-12-26 (Session 09) : B11/R5 réalisés — Media Library Pinterest finalisée en **métadonnées seules** : `dry_run` transmis, contrat de rapport corrigé (`pendingPermissions`/`authorizedCandidates`), contrat sourcé unique ; `flutter test` **216/216** (+5), backend **77 passés / 22 ignorés**. Prochaine priorité : vérification MongoDB/B2 (accès externes), puis tests ADB Android.
- 2026-12-26 (Session 10) : préparation des **tests sur téléphone physique** — scripts locaux (`run_app.ps1`, `run_phone.ps1`) alignés sur FastAPI `:8000` (gateway `version_cloud`) + option `adb reverse`, procédure `docs/ANDROID_DEVICE_TESTING.md` réécrite ; backend **77 passés / 22 ignorés**, `flutter analyze` 0 issue, `flutter test` **216/216**. Reste : exécution ADB sur poste local (`adb` absent en sandbox).
- 2026-12-26 (Session 11) : **`/nutrition/*` migrés vers FastAPI** (`POST /api/nutrition/search` ciqual + openfoodfacts ; `GET /api/nutrition/barcode/{barcode}` — contrat Express identique, 16 tests) et **diagnostic MongoDB** de l'écart `/api/health` (503 attendu en sandbox ; correctif non destructif `uriConfigured`/`hint`, 2 tests, doc `docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md`) ; backend **95 passés / 22 ignorés** (+18). Flutter non exécuté (SDK absent du sandbox ; modifs 100 % Python). Reste B4 : `/ai/meal-analysis`.
- 2026-12-26 (Session 12) : **sauvegarde Git** (commit `5c72e8e` poussé sur `origin/version_cloud`) ; **B10 complété** (index `athlete_assessments` + `password_resets`) ; **P10 doc livrée** (`ARCHITECTURE.md`, `API_DOCUMENTATION.md`, `DATABASE_DOCUMENTATION.md`, `DEPLOYMENT_GUIDE.md`, `TEST_REPORT.md`, `PROJECT_COMPLETION_REPORT.md`, `server/env.example`) ; `README.md` corrigé (référence config inexistante). Backend **95 passés / 22 ignorés** ; scan secrets vert ; Flutter non exécuté (SDK absent).
- 2026-12-26 (Session 13) : **B4 achevé** — `POST /api/ai/meal-analysis` migré vers FastAPI (vision repas ; contrat Express identique : 400 image invalide, 413 photo trop volumineuse, 503 sans clé, 422 sans aliment, 502 échec fournisseur ; sanitisation fidèle ; 9 tests). **Migration IA Express → FastAPI complète.** Backend **104 passés / 22 ignorés** ; scan secrets vert ; Flutter non exécuté (SDK absent ; modifs 100 % Python). Environnement de test reconstruit (venv Python 3.12.16 + `setuptools<81`).
- 2026-12-26 (Session 14) : **B12 ajouté et réalisé** — flux social `/publications*` migré vers FastAPI (`publication_service.py` + `routers/publications.py` ; liste paginée/filtres, création, likes, commentaires, suppression auteur/admin ; contrat Express identique ; 7 tests). **Plus aucune route métier Express résiduelle** (le proxy ne sert que de filet de sécurité optionnel). Backend **111 passés / 22 ignorés** ; scan secrets vert ; Flutter non exécuté (SDK absent ; modifs 100 % Python).
- 2026-01-01 (Session 16) : **B6 lot 1 réalisé** — script de migration idempotente SQLite → MongoDB (`backend/scripts/migrate_sqlite_to_mongo.py`) + 8 tests hors-ligne. Non destructif : simulation par défaut (`--apply` requis), **upsert uniquement**, aucun `delete`. Lot 1 : `training_programs`, `coach_athletes`, `coach_notes`, `program_assignments`, `completed_sessions_local`→`sessions`, `water_tracking`, `teams`, `body_measurements`. Backend **135 passés / 22 ignorés** (+8) ; `Secret scan passed.` ; Flutter non exécuté (SDK absent ; modifs 100 % Python). Reste : lot 2 (tables santé/repas, arbitrage de schéma + consentement) et exécution live (poste propriétaire, `MONGODB_URI`).
- 2027-01-02 (Session 18) : **validation de schéma MongoDB `$jsonSchema` réalisée** (item P3 ouvert) — `backend/app/schemas.py` (collections à contrat stable : `users`, `refresh_sessions`, `password_resets`, `ai_usage`), CLI `backend/scripts/ensure_validators_cli.py` (`--dry-run`/`--apply`, jamais automatique), 7 tests hors-ligne. Additif et non destructif (`collMod`/`create_collection`, `validationLevel="moderate"`, aucun document modifié). Backend **146 passés / 22 ignorés / 0 échec** (+7) ; `Secret scan passed.`. Reste : exécution **live** `--apply` (bloquée par `MONGODB_URI` absent).
- 2027-01-02 (Session 19) : **R2 réalisé (livraison e-mail pluggable)** — `backend/app/mailer.py` (`MAIL_MODE` : auto/smtp/outbox/disabled ; SMTP seulement si `SMTP_HOST` fourni, sinon aucun envoi) câblé sur `POST /api/auth/forgot-password` ; jeton **jamais journalisé ni renvoyé**, envoi non bloquant. 11 tests hors-ligne (10 unitaires + 1 intégration outbox). Backend **157 passés / 22 ignorés / 0 échec** (+11) ; `Secret scan passed.` ; Flutter non exécuté (SDK absent ; modifs 100 % Python). Reste : fournir `SMTP_*` + `APP_BASE_URL` (non bloquant). Environnement de test reconstruit (venv recréé dans le sandbox).
