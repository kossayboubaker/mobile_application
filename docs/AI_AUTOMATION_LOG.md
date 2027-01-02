# AI Automation — Journal d'exécution (Sport Energy)

Chronologie des sessions autonomes. Chaque entrée liste la tâche, les fichiers
touchés, les commandes réellement exécutées et leurs résultats mesurés.

---

## Session 01 — 2026-12-26

**Objectif :** mise en place du système de suivi autonome + une tâche de
développement vérifiée.

### Étape 0 — Audit / reprise de contexte
- Branche observée : `feature/cloud-video-library` (HEAD `3a2eb08`), avec un lot
  important de travail non commité (Phase 5 CV, bibliothèque média, analytique).
- Documents de progression (`docs/AI_AUTOMATION_*`) : **absents** → créés après audit.
- État mesuré (avant toute modification) :
  - `flutter analyze` → **0 issue**
  - `flutter test` → **191 passed**
  - `python -m pytest tests -q` (backend) → **14 passed, 21 skipped, 40 failed**
    (échecs = `ServerSelectionTimeoutError` / `SSL: TLSV1_ALERT_INTERNAL_ERROR`
    sur MongoDB Atlas → blocage externe, non imputable au code).

### Étape 1 — Tâche sélectionnée
Compléter la page « Créer un programme » (coach), qui contenait 2 `TODO` bloquants
dans `lib/pages/coach/create_program_page.dart` :
- sélection d'exercices depuis la bibliothèque,
- planification hebdomadaire des exercices.

Impact évalué : page réellement routée (`/coach/create_program`) et liée depuis
`coach_programs_page.dart`. Aucune fonctionnalité existante retirée.

### Étape 2 — Implémentation
- `lib/pages/coach/create_program_page.dart` :
  - étape « Exercices » : recherche + liste multi-sélection depuis
    `ExerciseCatalogRepository`, chips des exercices sélectionnés (suppression
    individuelle), états de chargement / erreur / vide honnêtes ;
  - étape « Planning » : association optionnelle de chaque exercice à un jour
    (Lundi→Dimanche), agrégée en `Map<String, List<String>>` au moment de
    l'enregistrement ;
  - constructeur enrichi (`catalogRepository`, `programProvider`) pour un usage
    hors-ligne en test ;
  - **correction d'un bug latent découvert** : le code lisait
    `Provider.of<CoachProgramProvider>(context)` depuis le `context` de l'État,
    *au-dessus* du provider créé dans `build()` → `ProviderNotFoundException` à
    l'enregistrement. Le provider est désormais détenu par l'État et injecté via
    `ChangeNotifierProvider.value`.
- `test/widgets/create_program_page_test.dart` (nouveau) : 2 tests widget
  (sélection + planning persistés ; invite quand aucun exercice sélectionné).

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat |
| --- | --- |
| `flutter analyze` | **0 issue** |
| `flutter test test/widgets/create_program_page_test.dart` | **2 passed** |
| `flutter test` (suite complète) | **193 passed** (191 + 2) |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 01) pour le bilan et la tâche suivante.

---

## Session 02 — 2026-12-26

**Objectif :** consolider la base MongoDB (index des chemins chauds) après
vérification de l'état réel des tâches précédentes.

### Étape 0 — Audit / reprise de contexte
- Branche : `feature/cloud-video-library` (HEAD `3bb7393`, état de Session 01 commité).
- Documents de progression lus : roadmap, log, rapport, backlog.
- **Vérification des tâches réputées ouvertes** (règle « ne jamais supposer un succès sans vérifier ») :
  - `create_program_page.dart` (B2) → **déjà complété** : aucun `TODO` restant,
    sélection d'exercices + planning implémentés, `test/widgets/create_program_page_test.dart` présent.
  - Persistance sécurisée du refresh token (B3) → **déjà implémenté** :
    `flutter_secure_storage ^11.2.0` + `lib/services/token_storage.dart` câblé via
    `MongoApiService`/`AuthService` (auto-login au démarrage).
  - IDOR écritures santé (R1) → **déjà mitigé** : ownership `athlete_id`/`userId`
    appliqué dans tous les services athlète, avec tests d'isolation existants.
- État mesuré (avant modification) :
  - `flutter analyze` → **0 issue** ; `flutter test` → **193 passed**.
  - `python -m pytest -q` (mode `SPORT_ENERGY_TEST_MODE=mock`) → **54 passed, 21 skipped**.

### Étape 1 — Tâche sélectionnée
**P3/P9 — Consolidation des index MongoDB** (chemins chauds). Tâche non bloquée
par les services externes, vérifiable hors-ligne, non destructive. Le reste de la
file était soit déjà fait, soit dépendant d'une migration d'endpoints (P9),
soit hors périmètre.

### Étape 2 — Implémentation
- `backend/app/indexes.py` (nouveau) : `INDEX_SPECS` (index déclarés pour `users`,
  `refresh_sessions`, `sessions`, `meal_logs`, `water_tracking`,
  `body_measurements`, `fitness_goals`, `athlete_activity_history`,
  `athlete_profiles`, `cv_sessions`, `feature_content`, `exercises`, `videos`,
  `foods`) + `ensure_indexes(db, dry_run=False)` **additif et idempotent**.
  Une erreur par index (ex. clé dupliquée bloquant un index unique) est consignée
  dans `failed` sans interrompre le reste ni lever d'exception.
- `backend/scripts/ensure_indexes_cli.py` (nouveau) : CLI `--dry-run` / `--apply` ;
  jamais exécuté automatiquement au démarrage.
- `backend/tests/test_indexes.py` (nouveau) : 4 tests (création complète,
  idempotence, `dry-run` sans écriture, clé dupliquée signalée sans exception).
- `backend/README.md` : section « Consolidation des index MongoDB (P3) ».

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest tests/test_indexes.py -q` | **4 passed** |
| `python -m pytest -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **58 passed, 21 skipped, 0 failed** |
| `python scripts/ensure_indexes_cli.py --dry-run` | erreur propre `database_unreachable` (Atlas injoignable), aucun crash |
| `flutter analyze` | **0 issue** |
| `flutter test` | **193 passed** |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 02) pour le bilan et la tâche suivante.

---

## Session 03 — 2026-12-26

**Objectif :** stabiliser la suite de tests Flutter après détection d'un échec
réel à l'exécution complète.

### Étape 0 — Audit / reprise de contexte
- Branche : `feature/cloud-video-library`, avec un lot de travail non commité
  (Phase 5 CV, médias, analytique, index P3).
- Documents de progression lus : roadmap, log, rapport, backlog.
- **Vérifications d'état (règle « ne jamais supposer »)** :
  - `flutter analyze` → **0 issue**.
  - `python -m pytest -q` (`SPORT_ENERGY_TEST_MODE=mock`) → **58 passed, 21 skipped**.
  - `flutter test` (suite complète) → **192 passed, 1 failed** :
    `test/services/media_cache_service_test.dart` → « persiste et recharge la
    position de reprise ».
- Le même test **passe en isolation** (`flutter test test/services/media_cache_service_test.dart`
  → 21 passed) → caractère **instable/ordre-dépendant** confirmé, et non une
  régression fonctionnelle.

### Étape 1 — Tâche sélectionnée
**P8 — Corriger le test Flutter instable** `media_cache_service_test.dart`
(position de reprise). Tâche vérifiable hors-ligne, non destructive, sans
impact fonctionnel (fichier de test uniquement).

### Étape 2 — Analyse & implémentation
- Cause racine : `MediaCacheService.saveResumePosition` persiste de façon
  « fire-and-forget » (`unawaited(_persistResumePositions())`) ; le test
  attendait un délai fixe de 80 ms avant de recharger, insuffisant lorsque la
  suite complète sature le CPU (isolats de tests exécutés en parallèle).
- Correctif (`test/services/media_cache_service_test.dart`) : remplacement du
  délai fixe par une **attente bornée déterministe** (sondage de `resume.json`
  jusqu'à 5 s) avant l'assertion de relecture. Aucune modification de code de
  production.

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `flutter analyze` | **0 issue** |
| `flutter test test/services/media_cache_service_test.dart` | **21 passed** |
| `flutter test` (suite complète) | **193 passed, 0 failed** |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 03) pour le bilan et la tâche
suivante recommandée.

---

## Session 04 — 2026-12-26

**Objectif :** livrer le **moteur de programme adaptatif par règles** (item P7,
déterministe, testable) — seule grande fonctionnalité encore absente de la Phase 3.

### Étape 0 — Audit / reprise de contexte
- Branche : **`version_cloud`** (HEAD `13a93be`, commit de référence demandé par
  le propriétaire). Aucun merge dans `main`.
- Documents lus : roadmap, log, rapport, backlog (`docs/AI_AUTOMATION_*`).
- **Baseline mesurée avant modification** (env Python 3.12 `/opt/se-venv`) :
  - `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) →
    **57 passed, 22 skipped, 0 failed**.
  - `python scripts/check_secrets.py` → `Secret scan passed.`
- Corrections préalables d'environnement de test (nécessaires pour une baseline
  verte sans `server/.env`) :
  - `backend/tests/conftest.py` : secrets de test déterministes (`JWT_SECRET`,
    `MEDIA_STREAM_SIGNING_SECRET`) posés **avant** l'import de `app.main` en mode mock.
  - `backend/app/cv/video_analysis_service.py` : validation d'en-tête de
    conteneur vidéo (`looks_like_video`) avant chargement du runtime → un fichier
    corrompu renvoie `400` (et non `503`), sans dépendre de MediaPipe/OpenCV.

### Étape 1 — Tâche sélectionnée
**P7 — Moteur de programme adaptatif par règles** (backlog B9). Conforme au
cahier des charges (`SPORT_ENERGY_MASTER_SPEC.md` §2) : génération par règles
déterministes, explication des recommandations, validation humaine, versionning.
Tâche vérifiable **hors-ligne** et **non destructive**.

### Étape 2 — Implémentation
- `backend/app/athlete/program_service.py` (nouveau) : moteur déterministe
  consommant profil athlète (niveau, disponibilité, matériel, blessures),
  objectifs actifs (`fitness_goals`) et catalogue d'exercices
  (`db.exercises`). Sélection **reproductible** (jeux identiques ⇒ programme
  identique), exclusion prudente des muscles des zones blessées, matériel
  normalisé (alias FR→jetons catalogue), prescriptions par objectif
  (séries/reps/repos/tempo), répartition hebdomadaire (1→6 séances).
  - `generate_plan` : **aperçu, aucune écriture**.
  - `activate_plan` : régénère côté serveur, **versionne** (v1, v2 …) et marque
    l'ancienne version `superseded` (jamais supprimée) — validation humaine.
  - `build_adaptation` : recommandation d'adaptation **indicative**
    (`autoApplied=False`) basée sur l'adhérence réelle (`activity_service`).
- `backend/app/routers/athlete_programs.py` (nouveau) : `POST /api/athlete/program/generate`,
  `POST /api/athlete/program/activate`, `GET /api/athlete/program/current`,
  `GET /api/athlete/program/history`, `GET /api/athlete/program/adaptation`,
  `GET /api/athlete/program/{version_id}`.
- `backend/app/athlete/schemas.py` : schéma `ProgramActivate` (label, note).
- `backend/app/main.py` : enregistrement du routeur (préfixe `/api`).
- `backend/app/indexes.py` : index `training_programs` (id unique, `userId+isActive`,
  `userId+version`) — additif, idempotent.
- `backend/tests/helpers.py` : nettoyage `training_programs` entre tests.
- `backend/tests/test_program_api.py` (nouveau) : 4 tests (déterminisme +
  pilotage par profil ; exclusion matériel/blessures ; activation → versions +
  historique + isolation entre utilisateurs ; adaptation dépendant d'un
  programme actif).

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests/test_program_api.py -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **4 passed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **61 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |

- **Bug réel corrigé pendant les tests** : `get_plan_version` référençait `db`
  sans l'affecter (`NameError`) → corrigé (`db = get_db()`).

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 04) pour le bilan et la tâche suivante.

---

## Session 05 — 2026-12-26

**Objectif :** brancher côté Flutter le **moteur de programme adaptatif** (item
P7/B9) sur les endpoints `/api/athlete/program/*` livrés en Session 04.

### Étape 0 — Audit / reprise de contexte
- Branche : **`version_cloud`** (HEAD `3955ca1`). Aucun merge dans `main`.
- Documents lus : roadmap, log, rapport, backlog.
- **Vérification des contrats FastAPI réels** avant tout code Flutter :
  `serialization.ok()` renvoie la charge **sans enveloppe** ; `/history` renvoie
  `{items,total,limit,offset}` directement ; `/current` et `/{id}` renvoient
  `{"program": …}` ; `/adaptation` renvoie `{"adaptation": …}`.

### Étape 1 — Tâche sélectionnée
**Wiring Flutter du moteur de programme adaptatif** (P7/B9). Objectif : parcours
complet (aperçu → activation versionnée → historique → adaptation indicative),
en respectant strictement les schémas FastAPI, `autoApplied=False`, et en
distinguant aperçu / activation / adaptation.

### Étape 2 — Implémentation
- `lib/models/athlete_program.dart` (nouveau) : `AthleteProgram`, `ProgramDay`,
  `ProgramExerciseEntry`, `ProgramBasedOn`, `ProgramVersionSummary`,
  `ProgramHistory`, `ProgramAdaptation`. Parsing **défensif** (aucune exception
  sur réponse invalide/partielle).
- `lib/services/athlete_program_service.dart` (nouveau) : `AthleteProgramService`
  (`isAvailable`, `generatePreview`, `activate`, `getCurrent`, `history`,
  `getVersion`, `getAdaptation`) via `MongoApiService` (base `/api`) ;
  `ProgramLabels` (matériel/difficulté). **Aucune logique métier dupliquée.**
- `lib/pages/athlete/athlete_program_page.dart` (nouveau) : 4 onglets — Aperçu
  (génération + activation), Programme actif, Historique (versions jamais
  supprimées), Adaptation (indicative, `Non appliquée`). États chargement / vide /
  erreur / non-connecté ; dialogue d'activation (label, note).
- `lib/routes/app_routes.dart` : `AppRoutes.athleteProgram = '/athlete/program'`.
- `lib/main.dart` : import + enregistrement de la route.
- `lib/pages/athlete/athlete_dashboard_360_page.dart` : point d'entrée (action
  AppBar « Programme d'entraînement »).
- Tests : `test/models/athlete_program_models_test.dart`,
  `test/services/athlete_program_service_test.dart`,
  `test/widgets/athlete_program_page_test.dart` (17 tests).

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `flutter analyze` | **0 issue** |
| `flutter test test/models/athlete_program_models_test.dart test/services/athlete_program_service_test.dart test/widgets/athlete_program_page_test.dart` | **17 passed** |
| `flutter test` (suite complète) | **210 passed, 0 failed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **61 passed, 22 skipped, 0 failed** (non-régression) |
| `python scripts/check_secrets.py` | `Secret scan passed.` |

- **Robustesse** : les tests de réponse invalide ont révélé des casts non sûrs
  (`as num?` / `as List?`) dans les modèles → remplacés par des helpers
  (`_asInt`/`_asDouble`/`_asNum`/`_asList`) ; une réponse malformée ne lève plus
  d'exception.

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 05) pour le bilan, la liste des
accès externes nécessaires (hors secrets) et la tâche suivante.

---

## Session 06 — 2026-12-26

**Objectif :** item suivant de la file — **P5/R3 — états vides & erreurs des
graphiques** (première tâche non destructive après le wiring Flutter).

### Étape 0 — Audit / reprise de contexte
- Branche : **`version_cloud`** (HEAD `6b3662f`, wiring Flutter Session 05 déjà
  committé/poussé). Aucun merge dans `main`, aucun force push.
- Audit de `lib/widgets/charts/` (`sport_bi_charts.dart`,
  `sport_analytics_charts.dart`) : la quasi-totalité des composants gèrent déjà
  un état vide explicite (`BiAreaTrendChart`, `BiBarComparisonChart`,
  `BiDonutBreakdownChart`, `BiCalendarHeatmap`, `BiStackedBarChart`,
  `BiScatterPlotChart`, `BiDataTableCard`, `BiGroupedBarChart`, `BiFunnelChart`,
  `BiWaterfallChart`).
- **Seul manque identifié** : `BiRadarProfileChart` renvoyait un
  `SizedBox.shrink()` **invisible** quand `axes.length < 3` ou que les longueurs
  `axes`/`values` divergeaient → l'utilisateur voyait un blanc sans explication.

### Étape 1 — Tâche sélectionnée
**P5/R3 — État vide explicite pour `BiRadarProfileChart`** (backlog R3). Tâche
non destructive, vérifiable hors-ligne, sans impact fonctionnel.

### Étape 2 — Implémentation
- `lib/widgets/charts/sport_bi_charts.dart` : `BiRadarProfileChart` expose
  désormais un paramètre `emptyMessage` (défaut
  « Pas assez de données pour afficher le profil. ») et affiche un état vide
  centré (`SportEnergyTextStyles.bodyMuted`) au lieu du `SizedBox.shrink()`,
  cohérent avec les autres graphiques.
- `test/widgets/bi_charts_test.dart` : nouveau test widget couvrant l'axes
  insuffisant (`axes.length < 3`) et le message personnalisé (`emptyMessage`).

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `flutter analyze` | **0 issue** |
| `flutter test test/widgets/bi_charts_test.dart` | **4 passed** |
| `flutter test` (suite complète) | **211 passed, 0 failed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **61 passed, 22 skipped, 0 failed** (non-régression) |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 06). Tâche suivante de la file :
P9/B4 — audit des contrats/dépendances des endpoints Express `/ai/*` puis
migration du premier vers FastAPI.

---

## Session 07 — 2026-12-26

**Objectif :** item 10 de la file — **P9/B4 — migration du premier endpoint
Express `/ai/*` vers FastAPI**, après audit des contrats et dépendances.

### Étape 0 — Audit des contrats & dépendances (`server/src/ai.js`, `routes.js`)
- Endpoints Express concernés : `POST /ai/ask`, `POST /ai/calories`,
  `POST /ai/meal-analysis`, `POST /nutrition/search`, `GET /nutrition/barcode/:barcode`
  → tous protégés uniquement par `aiRateLimit` (30 req/min par IP, **sans auth**).
- `POST /ai/calories` : **déterministe** (aucun fournisseur IA), dépend de la
  collection `foods` (CIQUAL 2025), contient `tokenize`/`foodMatchScore`/
  `findBestFood`/`calculateCalories`. Réponse `{result, items, unmatched, totals,
  model, tokens_used}` sans enveloppe ; `{error}` + 400 sur entrée invalide.
- `POST /ai/ask` et `POST /ai/meal-analysis` : dépendent d'OpenRouter (fournisseur
  externe, crédits épuisés) → non migrés dans cette étape.
- **Dépendance Flutter confirmée** : `lib/services/ai_proxy_service.dart` appelle
  `/ai/calories` via `MongoApiService` (préfixe `/api`) et ne lit que `data['result']`
  → le contrat FastAPI doit être identique.

### Étape 1 — Tâche sélectionnée
**Migration de `POST /api/ai/calories`** (endpoint le plus sûr : déterministe,
hors-ligne, sans fournisseur externe). Migration **additive** : Express reste actif.

### Étape 2 — Implémentation
- `backend/app/services/nutrition_service.py` (nouveau) : port fidèle de
  `server/src/ai.js` (`tokenize`, `strip_accents`, `food_match_score`,
  `find_best_food`, `calculate_calories`) avec arrondis JS reproduits
  (`Math.round` → arrondi .5 vers +∞). **Aucune valeur inventée.**
- `backend/app/routers/ai.py` (nouveau) : `POST /ai/calories` — `ai_rate_limit.check`
  (30 req/min, miroir Express), lecture corps via `read_json_body`, réponse `ok(...)`
  sans enveloppe, `ApiError(400, ...)` → `{"error": ...}`.
- `backend/app/main.py` : enregistrement du routeur `ai` (préfixe `/api`), avant le
  proxy attrape-tout.
- `backend/tests/test_ai_api.py` (nouveau) : 5 tests (déterminisme + portion,
  portion par défaut d'un plat curé, plat non trouvé sans invention de valeurs,
  entrées invalides 400, limiteur de débit 429). Aliments d'essai à noms uniques
  pour rester indépendants de l'ordre du catalogue CIQUAL seedé.

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests/test_ai_api.py -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **5 passed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **66 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 07). Tâche suivante : quotas IA par
utilisateur + gestion des erreurs fournisseur (préalable : migration de
`/ai/ask`).

---

## Session 08 — 2026-12-26

**Objectif :** item 3 de la file — **P9 — quotas IA par utilisateur + gestion des
erreurs de fournisseur**, avec migration additive de `POST /api/ai/ask`.

### Étape 0 — Audit / reprise de contexte
- Branche : **`version_cloud`** (HEAD `5e11b22`, migration `/ai/calories` déjà
  committée/poussée). Aucun merge dans `main`, aucun force push.
- Documents lus : roadmap, log, rapport, backlog.
- Vérification de l'état réel : `git status` → code P9 (quotas + fournisseur)
  présent mais **non committé** ; tests P9 **non exécutés**.
- **Contrats FastAPI confirmés** avant tests : `serialization.ok()` sans
  enveloppe ; `ApiError` → `{"error": …}` + en-têtes ; `get_optional_user`
  renvoie l'utilisateur Mongo authentifié (`idUtilisateur`).

### Étape 1 — Tâche sélectionnée
**P9 — quotas IA journaliers + erreurs fournisseur** (backlog B4). Préalable
nécessaire : porter `POST /ai/ask` côté FastAPI avec repli déterministe honnête.

### Étape 2 — Implémentation (additive, non destructive)
- `backend/app/services/text_utils.py` (nouveau) : `STOPWORDS`, `strip_accents`,
  `tokenize` partagés entre nutrition et RAG.
- `backend/app/services/nutrition_service.py` (refactoré) : réutilise
  `text_utils` (comportement identique, 5 tests `/ai/calories` toujours verts).
- `backend/app/config.py` : `openrouter_vision_model`, `openrouter_base_url`,
  `ai_daily_quota_user=300`, `ai_daily_quota_ip=120`.
- `backend/app/indexes.py` : index unique `ai_usage` (scope+key+day).
- `backend/app/services/ai_quota.py` (nouveau) : `enforce_ai_quota(request, user)`
  — compteur journalier UTC par utilisateur authentifié, repli par IP ; `429` +
  `Retry-After: 3600` au dépassement ; `reset_ai_usage()` pour les tests.
- `backend/app/services/ai_provider.py` (nouveau) : `call_openrouter` +
  `AiProviderError` normalisé (clé absente, réseau, HTTP ≥ 400, réponse vide),
  **sans jamais exposer de secret**.
- `backend/app/services/ai_service.py` (nouveau) : `ask_gym` — RAG catalogue
  exercices + CIQUAL, garde-fou médical, réponse **déterministe locale** sans clé
  ou en repli explicite (`warning`) si le fournisseur échoue.
- `backend/app/routers/ai.py` (étendu) : ajout `POST /ai/ask` + application de
  `enforce_ai_quota` sur `/ai/calories` et `/ai/ask`.
- `backend/tests/conftest.py` : réinitialisation `ai_usage` par test.
- `backend/tests/test_ai_quota_api.py` (nouveau) : 11 tests.

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests/test_ai_quota_api.py backend/tests/test_ai_api.py -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **16 passed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **77 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` | **0 issue** |
| `flutter test` (suite complète) | **211 passed, 0 failed** (non-régression) |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 08). Tâche suivante de la file :
finalisation de la Media Library Pinterest (modes d'intégration autorisés),
puis vérification MongoDB/Backblaze B2 et préparation des tests ADB Android.


## Session 09 — 2026-12-26

**Objectif :** item 4 de la file — **finalisation Media Library Pinterest** (modes
d'intégration autorisés), après audit.

### Étape 0 — Audit / reprise de contexte
- Branche `version_cloud` (HEAD `4c15ab5`). État réel vérifié via `git log`.
- Constat : le **branchement Flutter P7/B9** (Session 05, `6b3662f`), les états
  vides graphiques R3/P5 (Session 06, `6525663`), la migration `/ai/calories`
  (Session 07, `5e11b22`) et les quotas/fournisseur IA (Session 08, `4c15ab5`)
  sont **déjà livrés**.
- Media Library Pinterest déjà implémentée (import **métadonnées seules** +
  dry-run : backend `POST /api/admin/media/import/pinterest`, UI admin Flutter)
  mais **bloquée sur les droits** (inventaire 406 : 279 `permission_required`,
  127 `pending_verification`, **0 autorisé**) → aucune migration média réelle.

### Étape 1 — Tâche sélectionnée
Finaliser l'intégration Pinterest **dans les modes autorisés** (métadonnées
seules), sans télécharger ni reposter de média. Audit du contrat réel FastAPI
(clés de réponse + paramètre de mode) avant toute correction.

### Étape 2 — Défauts corrigés (non destructif)
- **`dry_run` non transmis** : `MediaPlaybackService.adminImportPinterest(dryRun)`
  acceptait un paramètre mais n'envoyait aucune requête `dry_run` → le serveur
  appliquait toujours son défaut. `MongoApiService.postJson` accepte désormais une
  `query` ; l'endpoint reçoit `?dry_run=true|false` conformément au contrat.
- **Clés de rapport erronées** : le dialogue admin lisait `permissionRequired` et
  `authorized`, alors que le **rapport d'import** renvoie `pendingPermissions` et
  `authorizedCandidates` (les anciennes clés appartiennent au *dashboard* média,
  pas au rapport). Le contrat est désormais **sourcé unique**
  (`MediaPlaybackService.pinterestImportMetrics`) et affiche les vrais compteurs.

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **77 passed, 22 skipped, 0 failed** |
| `flutter analyze` | **0 issue** |
| `flutter test` (suite complète) | **216 passed, 0 failed** (+5 tests Pinterest) |
| `python scripts/check_secrets.py` | `Secret scan passed.` |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 09). Tâche suivante : vérification
**MongoDB / Backblaze B2** (accès externes requis), puis préparation des **tests
ADB Android**.


## Session 10 — 2026-12-26

**Objectif :** item 6 de la file — **préparation des tests locaux sur téléphone
Android (ADB)** / règles de développement et de test sur appareil physique.

### Étape 0 — Audit / reprise de contexte
- Branche `version_cloud` (HEAD `4be091c`). État réel vérifié via `git log`.
- Le fichier de règle fourni par le propriétaire
  (`…/lib/services/SPORT ENERGY — RÈGLE OBLIGATOIRE … .md`) **n'était pas
  accessible** : il réside sur un poste Windows local, non synchronisé dans le
  sandbox (aucun `/workspace/.uploads`, aucune correspondance de nom). Le
  nécessaire **opérationnel** a donc été appliqué sur la base de l'existant.
- Constat Android : `android/app/src/debug/AndroidManifest.xml` autorise déjà le
  HTTP en clair (`usesCleartextTraffic="true"`) et la permission `INTERNET` est
  présente (`main` + `debug`) → **build debug OK** pour un appareil physique.
- Constat scripts/procédure : `run_app.ps1` / `run_phone.ps1` et
  `docs/ANDROID_DEVICE_TESTING.md` ciblaient **Express `:3000`** alors que la
  branche `version_cloud` expose **FastAPI `:8000`** comme gateway (modules migrés
  + proxy de secours vers Express via `EXPRESS_FALLBACK_URL`, cf. `routers/proxy.py`).

### Étape 1 — Tâche sélectionnée
Aligner le workflow « téléphone physique » sur la topologie réelle de
`version_cloud` (FastAPI `:8000`), sans casser la rétro-compatibilité Express.

### Étape 2 — Corrections (non destructif)
- `run_app.ps1` : port paramétrable `-Port` (défaut **8000**), nouvelle option
  `-AdbReverse` (`adb reverse tcp:<port>` → cible `localhost`), messages d'aide
  mis à jour (FastAPI + Express). Rétro-compat conservée : `-ApiUrl` et variable
  `MONGO_API_URL` du `.env` restent prioritaires.
- `run_phone.ps1` : transmet `-Port` / `-AdbReverse` à `run_app.ps1`.
- `docs/ANDROID_DEVICE_TESTING.md` : réécrite pour la topologie `version_cloud`
  (FastAPI `:8000` gateway + repli Express `:3000`, `adb reverse tcp:8000`,
  commandes `--dart-define=MONGO_API_URL=http://<ip>:8000`, note HTTP-clair
  debug-only, usage des scripts locaux, parcours programme à vérifier).

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **77 passed, 22 skipped, 0 failed** |
| `flutter analyze` | **0 issue** |
| `flutter test` (suite complète) | **216 passed, 0 failed** |

### Étape 4 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 10). Reste (poste local, `adb`
absent en sandbox) : exécuter la procédure sur un appareil physique. Puis
poursuite : vérification **MongoDB / Backblaze B2** (accès externes requis).

### Complément — règle du propriétaire
La règle « dev + test sur téléphone physique » a été fournie par le propriétaire
et **stockée** dans `docs/REGLE_DEV_TEST_TELEPHONE_PHYSIQUE.md` ; elle est
référencée depuis `docs/ANDROID_DEVICE_TESTING.md` (§0). Diagnostic d'accès :
`adb`/Android SDK **absents** en sandbox (pas d'USB) → tests physiques
**non exécutés** (jamais simulés), à faire sur un poste local avec ADB.

---

## Session 11 — 2026-12-26

**Objectif :** deux tâches indépendantes non bloquées par des services externes —
(1) diagnostic de l'écart `/api/health` `dbConnected=false` remonté par le
propriétaire, (2) poursuite de la migration Express → FastAPI avec les routes
`/nutrition/*` (fin du « Reste » de B4).

### Étape 0 — Audit / reprise de contexte
- Branche : **`version_cloud`** (HEAD `d61b833`, synchronisé avec
  `origin/version_cloud`). Aucun merge dans `main`, aucun force push.
- Environnement : Python 3.12 disponible ; **Flutter/Dart ABSENTS** de ce sandbox
  (contrairement aux sessions précédentes) et `adb` absent → `flutter analyze` /
  `flutter test` **non exécutables ici**.
- **Baseline mesurée** (`SPORT_ENERGY_TEST_MODE=mock`, venv Python 3.12) :
  `python -m pytest backend/tests -q` → **77 passed, 22 skipped, 0 failed** ;
  `python scripts/check_secrets.py` → `Secret scan passed.`
- `server/.env` **absent** → `MONGODB_URI` non configuré.

### Étape 1 — Diagnostic MongoDB (écart tests/`health`)
- Cause : les tests tournent en `SPORT_ENERGY_TEST_MODE=mock` (mongomock, aucune
  connexion réseau) ; `/api/health` interroge réellement la base via
  `db.command("ping")`. La suite peut donc être verte **alors que la base est
  injoignable**.
- Deux 503 distincts : sandbox (`RuntimeError`, URI absent) vs poste local
  (`ServerSelectionTimeoutError`, URI présent mais cluster injoignable).
- Correctif non destructif : `/api/health` (échec) expose désormais
  `uriConfigured` + un `hint` non secret. Document complet :
  `docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md`.

### Étape 2 — Migration `/nutrition/*` vers FastAPI (suite B4)
Port fidèle de `server/src/ai.js` (contrat Express identique) :
- `POST /api/nutrition/search` : `source=ciqual` (recherche déterministe CIQUAL)
  ou `source=openfoodfacts` (barcode) ;
- `GET  /api/nutrition/barcode/{barcode}` (Open Food Facts v2).
Seule la limitation de débit (`ai_rate_limit`, 30 req/min) s'applique, comme
Express ; **pas** de quota IA (routes nutrition déterministes). Migration
**additive** : Express reste actif.

### Étape 3 — Implémentation
- `backend/app/services/nutrition_service.py` : `map_food_to_record`,
  `nutrition_search`, `barcode_lookup` (httpx, timeout, `User-Agent`, aucune
  donnée stockée/redistribuée).
- `backend/app/routers/ai.py` : `POST /ai/nutrition/search` + `GET
  /nutrition/barcode/{barcode}` (+ docstring à jour).
- `backend/app/routers/health.py` : `uriConfigured` + `hint` sur l'échec.
- `backend/app/main.py` : commentaire de routeur actualisé.
- `backend/tests/test_nutrition_api.py` (nouveau, 16 tests) et
  `backend/tests/test_health_api.py` (nouveau, 2 tests).

### Étape 4 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests/test_nutrition_api.py backend/tests/test_health_api.py -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **18 passed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **95 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (Flutter absent du sandbox ; modif. 100 % Python) |

### Étape 5 — Suite
Voir `docs/AI_AUTOMATION_REPORT.md` (session 11). Reste B4 : `/ai/meal-analysis`
(fournisseur vision). Autres restes : vérification MongoDB/B2 (accès externes),
tests ADB (poste local).

---

## Session 12 — 2026-12-26

**Objectif :** sauvegarde du travail Session 11 (Phase 9) **et** livraison de la
documentation exigée en Phase 10, plus correction d'un écart base réel.

### Étape 0 — Sauvegarde Git (Phase 9)
- `git status` vérifié : modifications Session 11 non commitées.
- Diff relu (aucun secret) ; identité git absente → commit effectué via variables
  d'environnement `GIT_AUTHOR_*`/`GIT_COMMITTER_*` (aucune modification de config
  git).
- Commit **`5c72e8e`** puis `git push origin version_cloud`
  → `d61b833..5c72e8e version_cloud -> version_cloud`. Branche `main` intouchée.

### Étape 1 — Audit ciblé pour documentation
Inventaire réel extrait du code : **72 routes FastAPI** (15 publiques, 41 `auth`,
16 `admin`), **21 collections** MongoDB avec champs réels, table complète des
index (`backend/app/indexes.py`), logique du proxy Express
(`backend/app/routers/proxy.py`) et routes Express résiduelles (`/publications*`,
`/ai/meal-analysis`).

### Étape 2 — Correction base réelle (Phase 2/P3)
Deux collections utilisées par le code **sans index déclaré** :
- `athlete_assessments` → index `user_assessments_recent` `(userId, assessedAt desc)` ;
- `password_resets` → index `password_reset_token` `(tokenHash, used)`.
Ajout **additif et non destructif** dans `backend/app/indexes.py` (couverts
automatiquement par `test_indexes.py`, générique). Toujours appliqués uniquement
via la CLI (`--dry-run`/`--apply`).

### Étape 3 — Cohérence config
- `README.md` référençait `server/.env.example` **inexistant** (et ignoré par
  `.gitignore`). Création du modèle **`server/env.example`** (placeholders, aucun
  secret) + mise à jour du README (FastAPI + Express, variables requises).

### Étape 4 — Documentation de livraison (Phase 10)
Créés : `ARCHITECTURE.md`, `API_DOCUMENTATION.md`, `DATABASE_DOCUMENTATION.md`,
`DEPLOYMENT_GUIDE.md`, `TEST_REPORT.md`, `PROJECT_COMPLETION_REPORT.md`.

### Étape 5 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests/test_indexes.py -q` (`mock`) | **4 passed** |
| `python -m pytest backend/tests -q` (`mock`) | **95 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (Flutter absent du sandbox) |

### Étape 6 — Suite
Reste B4 : `/ai/meal-analysis` (vision). Appliquer les index en live
(`ensure_indexes_cli.py --apply`) une fois `MONGODB_URI` fourni ; re-jouer Flutter
sur un poste avec SDK.

---

## Session 13 — 2026-12-26

**Objectif :** terminer le dernier reste de la migration IA (Phase 9/B4) :
porter `POST /api/ai/meal-analysis` d'Express vers FastAPI, en parité stricte,
avec tests, puis sauvegarder sur `origin/version_cloud`.

### Étape 0 — Reprise de contexte
- Branche `version_cloud`, HEAD `b3ed321`, arbre propre.
- Environnement de test reconstruit (le sandbox avait été réinitialisé) :
  - Python du système = 3.14 (wheels `pydantic-core` indisponibles) → venv créé
    avec **Python 3.12.16** (version cible du projet) ;
  - `pip install -r backend/requirements-dev.txt -r backend/requirements.txt` +
    `setuptools<81` (mongomock 4.1.2 requiert `pkg_resources`, retiré de
    setuptools ≥ 81). Aucune modification des fichiers de requirements.

### Étape 1 — Lecture du code source réel
- `server/src/ai.js#mealPhotoAnalysis` (l.529-573) : validation image
  (`data:image/`, sinon 400), taille (`>6 Mio`, sinon 413), `503` si
  `OPENROUTER_API_KEY` absente, appel vision, extraction JSON, `422` si aucun
  aliment, `502` en cas d'échec.
- Helpers `extractJsonObject` (l.500) et `sanitizeSuggestion` (l.511) à porter.
- Route Express : `routes.js` (`router.post('/ai/meal-analysis', aiRateLimit, …)`).
- Portage côté FastAPI : `ai_provider.call_openrouter` + `config.openrouter_vision_model`.

### Étape 2 — Implémentation (`backend/app/services/ai_service.py`)
- Porté `_extract_json_object`, `_sanitize_suggestion` (+ `_clamp_js_number`) et
  `meal_photo_analysis`, en parité stricte avec la version JS :
  - `_clamp_js_number` reproduit `Number` + `Number.isFinite` via `js_number`
    (normalise les entiers comme `JSON.stringify`) ;
  - swap portion min/max, alternatives filtrées (chaînes, ≤ 5, ≤ 120 car.),
    confiance bornée `[0,1]`.
- Porté la route dans `backend/app/routers/ai.py`
  (`POST /api/ai/meal-analysis`, `ai_rate_limit` + `enforce_ai_quota`, comme les
  autres routes `/ai/*`). Commentaire mis à jour dans `backend/app/main.py`.

### Étape 3 — Tests (`backend/tests/test_ai_api.py`)
9 tests ajoutés (image invalide 400, photo trop volumineuse 413, `503` sans clé,
sanitisation complète des items, JSON encadré par ```, `422` sans aliment,
`502` non-JSON, `502` erreur fournisseur, rate-limit 429). Fournisseur simulé via
`monkeypatch` de `ai_service.call_openrouter` — aucun appel réseau réel.

### Étape 4 — Documentation
- `ARCHITECTURE.md` : `/ai/meal-analysis` retiré des routes « non migrées » ;
  marqué migré (avec `503` si clé absente).
- `API_DOCUMENTATION.md` : ligne de route ajoutée ; proxy ne liste plus que
  `/publications*`.

### Étape 5 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **104 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (Flutter absent du sandbox ; modif. 100 % Python) |

### Étape 6 — Suite
Migration IA désormais complète côté FastAPI (calories/ask/meal-analysis +
nutrition). Restes : index en live (`--apply` avec `MONGODB_URI`), vérif.
MongoDB/B2 live, tests Flutter/ADB sur poste local.

---

## Session 14 — 2026-12-26

**Objectif :** terminer la migration des dernières routes Express résiduelles
hors services externes : le flux social `POST/GET/DELETE /api/publications*`
(utilisé par Flutter `publication_service.dart` / `publications_page.dart`), en
parité stricte avec `server/src/routes.js`, avec tests et sauvegarde sur
`origin/version_cloud`.

### Étape 0 — Reprise de contexte
- Branche `version_cloud`, HEAD `8612328`, arbre propre.
- Environnement de test opérationnel (`/workspace/.venv`, Python 3.12.16).

### Étape 1 — Lecture du code source réel
- `server/src/routes.js` (l.612-788) : `serializePublication`, `GET /publications`,
  `POST /publications`, `POST /publications/:id/like`,
  `GET/POST /publications/:id/comments`, `DELETE /publications/:id`.
- `lib/services/publication_service.dart` + `lib/models/publication.dart` :
  contrat Flutter attendu (champs `likedByMe`, `commentsCount`, `canDelete`, …).
- Conventions FastAPI : `serialization.py` (`ok`, `iso_js`, `clamp_limit`,
  `clamp_offset`), `security.py` (`get_optional_user`, `require_user`,
  `ADMIN_ROLE_ALIASES`), `errors.py` (`ApiError`).

### Étape 2 — Implémentation
- `backend/app/services/publication_service.py` (nouveau) : `serialize_publication`,
  `list_publications`, `create_publication`, `toggle_like`, `list_comments`,
  `add_comment`, `delete_publication` — parité stricte (validations 400, `403`
  auteur/admin, `404`, `ObjectId.isValid` → 400 « Identifiant invalide. »,
  `createdAt` ISO-8601).
- `backend/app/routers/publications.py` (nouveau) : 6 routes montées sous `/api`.
- `backend/app/main.py` : routeur `publications` inclus **avant** le proxy.

### Étape 3 — Tests (`backend/tests/test_publications_api.py`)
7 tests (auth requise, cycle complet création→feed→like→commentaire→suppression,
validations de création, permissions de suppression, identifiants invalides/404,
validations de commentaire, filtres & pagination) avec `mongomock` et fixture
d'isolation (purge des collections sociales).

### Étape 4 — Documentation
- `ARCHITECTURE.md` : `/publications*` passées de « non migrées » à « migrées » ;
  routeur `publications.py` ajouté au tableau ; diagramme mis à jour.
- `API_DOCUMENTATION.md` : nouvelle section 8 « Publications » ; renumérotation
  des sections suivantes ; proxy ne liste plus aucune route résiduelle.
- `backend/README.md` : section résiduelle mise à jour.

### Étape 5 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests/test_publications_api.py -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **7 passed** |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **111 passed, 22 skipped, 0 failed** |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (Flutter absent du sandbox ; modif. 100 % Python) |

### Étape 6 — Suite
Migration Express → FastAPI désormais complète pour l'ensemble des routes métier
(catalogue, auth, users, sessions/meals/water, publications, IA, nutrition). Le
proxy ne sert plus que de filet de sécurité optionnel. Restes : index en live
(`--apply` avec `MONGODB_URI`), vérif. MongoDB/B2 live, tests Flutter/ADB sur
poste local.


## Session 15 — 2026-12-26

**Objectif :** exécuter le rôle « Accès navigateur, services externes et
intégrations autorisées » : vérifier l'état **réel** des intégrations (MongoDB
Atlas, Backblaze B2, Pinterest, fournisseur IA), préparer l'outillage de
vérification et tenir à jour la documentation exigée — **sans fabriquer de
connexion**.

### Étape 0 — Reprise de contexte
- Branche : **`trae/agent-HUaHoz`** (HEAD `227ff26`), arbre propre.
- Sandbox réinitialisé → env Python 3.12 recréé (`/workspace/.venv`, `uv` +
  `setuptools<81` pour mongomock 4.1.2). Flutter/`adb` absents.
- `server/.env` **absent** ; aucun secret dans l'environnement (vérifié par nom
  de variable).

### Étape 1 — Vérification réseau (egress) en lecture seule
Contrôle HTTP via le proxy egress. Tous les hôtes sont **joignables** mais
**aucun n'est authentifié** :

| Cible | Résultat |
| --- | --- |
| `openrouter.ai/api/v1/models` | HTTP 200 |
| `api.pinterest.com/v5/user_account` | HTTP 401 (auth requise) |
| `s3.us-west-004.backblazeb2.com` | HTTP 403 (auth requise) |
| `api.backblazeb2.com/b2api/v3/b2_authorize_account` | HTTP 401 (auth requise) |
| `cloud.mongodb.com` | HTTP 303 |

### Étape 2 — Outillage préparé (section F : « préparer le code »)
- `backend/scripts/verify_integrations.py` (nouveau) : vérificateur **lecture
  seule** de l'état des intégrations (config seule, ou `--probe`). **N'affiche
  jamais de valeur de secret** (noms de variables + booléens uniquement). Les
  sondes ne s'exécutent que si le service est configuré et se limitent à des
  opérations de lecture : MongoDB `ping`, B2 `HeadObject` sur clé sentinelle,
  IA `GET /models`.
- `backend/tests/test_verify_integrations.py` (nouveau) : 9 tests hors-ligne
  (états bloqués/configurés, sondes OK/échec via fakes, absence de fuite de
  secret dans le rapport).

### Étape 3 — Documentation exigée mise à jour
- `docs/INTEGRATIONS_STATUS.md` : §0 « Vérification automatisée » + résultat
  mesuré ; lignes « Réseau (egress) joignable » ; renvoi au vérificateur.
- `docs/EXTERNAL_SERVICES_CONFIGURATION.md` : §1 (outil de vérification) ;
  §7 état des dépendances (distinction **joignable** ≠ **authentifié**).

### Étape 4 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `python -m pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **120 passed, 22 skipped, 0 failed** (+9) |
| `python backend/scripts/verify_integrations.py` | `ok=false` (mongodb/b2/ai `blocked_config` ; pinterest `limited`) |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (Flutter absent du sandbox ; modif. 100 % Python/docs) |

### Étape 5 — Accès à fournir par le propriétaire (aucun secret en dépôt)
1. **MongoDB Atlas** : `MONGODB_URI` (utilisateur least-privilege `readWrite`
   sur `sport_energy`) + autoriser l'IP d'exécution (Network Access).
2. **Backblaze B2** : `MEDIA_S3_ENDPOINT_URL`/`_REGION`/`_BUCKET` + clés
   read/write restreintes au préfixe `media/`.
3. **Fournisseur IA** : `OPENROUTER_API_KEY` (+ crédits).
4. **Pinterest** : jeton OAuth lecture (métadonnées) — sinon intégration limitée
   à l'inventaire local (mode autorisé actuel).

Après fourniture : `python backend/scripts/verify_integrations.py --probe` doit
passer à `ready`.

### Étape 6 — Suite
Appliquer les index en live (`ensure_indexes_cli.py --apply`) une fois
`MONGODB_URI` fourni ; tests Flutter/ADB sur poste local ; tests B2/Pinterest
live après autorisation.

---

## Session 16 — 2026-01-01

**Objectif (backlog B6) :** outiller la migration **idempotente** des données
locales SQLite (cache Flutter) vers MongoDB, lot 1, sans perte ni destruction.

### Étape 0 — Audit / reprise
- Branche `version_cloud` (dépôt = clone superficiel, un seul commit `115b6f5` ;
  l'arbre de travail contient tout le travail des sessions 01→15).
- Backend relancé hors-ligne (`SPORT_ENERGY_TEST_MODE=mock`) : **127 passed,
  22 skipped** (baseline avant tâche) ; `check_secrets.py` vert.

### Étape 1 — Tâche sélectionnée
`MIGRATION_GAP_ANALYSIS.md` §4.6 décrit un script d'export idempotent
(SQLite → Mongo, clé stable, upsert, aucun delete) **non exécuté**. Le backlog
B6 le référence comme « à faire ». Retenu car : concret, testable hors-ligne
(mongomock + SQLite temporaire), sans dépendance à un accès externe.

Périmètre du **lot 1** (mappages arbitrés) : `training_programs`,
`coach_athletes`, `coach_notes`, `program_assignments`,
`completed_sessions_local` → **`sessions`**, `water_tracking`, `teams`,
`body_measurements` (éclatée en mesures `height`/`weight`/`bmi`).
Hors périmètre (schéma non arbitré, documenté) : `meals`, `meal_assignments`,
`pain_reports`, `rpe_sessions`, `pose_sessions`, `meal_analyses`.

### Étape 2 — Implémentation
- `backend/scripts/migrate_sqlite_to_mongo.py` : **simulation par défaut**
  (`--apply` requis pour écrire), **upsert uniquement** (jamais de `delete`),
  idempotence par clé stable (`id` source ou identifiant composite
  déterministe `sqlite:<table>:<clés>`), lots de 500, marqueurs
  `migrationBatchId`/`migratedAt`, rapport JSON (comptages lus/créés/màj/ignorés
  + `sha256` du fichier SQLite).
- Choix documenté : `completed_sessions_local` est projetée vers la collection
  **`sessions`** (et non `workout_sessions`) avec les champs attendus par
  `activity_service.project_sessions` (`athlete_id`, `completed_at`,
  `duration_minutes`, `rpe`, `estimated_calories`) afin que la séance migrée
  apparaisse réellement dans l'analytique. Divergence assumée vs plan §3.

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `pytest backend/tests/test_migrate_sqlite_to_mongo.py -q` | **8 passed** |
| `pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **135 passed, 22 skipped, 0 failed** (+8) |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (SDK absent du sandbox ; 0 fichier Dart modifié) |

Les 8 tests verrouillent : absence d'écriture en simulation, création des
documents attendus, **idempotence** (2ᵉ passage : 0 création, comptes stables),
**non-destruction** (documents préexistants conservés), exclusion et signalement
des tables hors périmètre, table absente signalée, filtre `--tables`, fichier
SQLite manquant → erreur.

### Étape 4 — Suite (lot 2, non fait)
`meals`/`meal_assignments`/`pain_reports`/`rpe_sessions`/`pose_sessions`/
`meal_analyses` : nécessitent un arbitrage de schéma (+ consentement pour les
données de santé) avant tout mappage — jamais deviné.

## Session 17 — 2027-01-01

**Objectif (§11) :** services externes & intégrations autorisées — vérifier
l'état réel, préparer le code, documenter les autorisations manquantes, sans
jamais prétendre à une connexion non vérifiée.

### Étape 1 — Vérification (lecture seule, sans credential)
- Outil `backend/scripts/verify_integrations.py` **étendu** d'une sonde
  `--network` : joignabilité HTTPS des points d'entrée publics, **sans
  authentification** (tout code HTTP, y compris 401/403, prouve la
  joignabilité). 4 tests hors-ligne ajoutés (getter injecté ; aucun réseau en CI).
- Résultat mesuré (`--network`, réseau réel via proxy egress) :
  MongoDB `cloud.mongodb.com` → 200 ; B2 `api.backblazeb2.com` → 401 ;
  IA `openrouter.ai/api/v1/models` → 200 ; Pinterest `api.pinterest.com/v5` → 401.
- Configuration : **tous `blocked_config`/`limited`** (`MONGODB_URI`,
  `OPENROUTER_API_KEY`, endpoint/région/clés B2 absents ; `server/.env` absent).

### Étape 2 — Documentation
- `docs/INTEGRATIONS_STATUS.md` §0 : résultats `--network` remesurés ;
  §2 : compteur tests mis à jour (**139 passed, 22 skipped**).
- `docs/EXTERNAL_SERVICES_CONFIGURATION.md` §1/§7 : commande `--network`
  ajoutée + **checklist d'autorisation propriétaire** (7 lignes).

### Étape 3 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `pytest tests/test_verify_integrations.py -q` | **13 passed** |
| `pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **139 passed, 22 skipped, 0 failed** |
| `verify_integrations.py --network` (réseau réel) | 4/4 hôtes joignables, `ok=false` (aucun authentifié) |
| `python scripts/check_secrets.py` | à confirmer avant commit |

### Étape 4 — Blocages restants (autorisation propriétaire requise)
Aucune connexion authentifiée n'a été établie : `MONGODB_URI`, clés B2,
`OPENROUTER_API_KEY` et jeton OAuth Pinterest restent à fournir hors dépôt
(cf. `docs/EXTERNAL_SERVICES_CONFIGURATION.md` §7, checklist). Aucune donnée
de production lue/écrite/supprimée.

## Session 18 — 2027-01-02

**Objectif (P3) :** consolider la **validation de schéma MongoDB** (`$jsonSchema`)
restée ouverte à la roadmap, en miroir de la consolidation d'index (`Session 02`).

### Étape 0 — Audit / reprise de contexte
- Branche `version_cloud`, HEAD `93625d8`, arbre propre.
- Baseline re-mesurée avant modification : `SPORT_ENERGY_TEST_MODE=mock
  pytest backend/tests -q` → **139 passed, 22 skipped, 0 failed** ;
  `python scripts/check_secrets.py` → `Secret scan passed.`
- Contrats vérifiés aux points d'insertion réels (les **deux** backends) :
  `users` (auth.register + users.create_user FastAPI ; `routes.js` Express),
  `refresh_sessions` (`tokens.js`/`tokens.py`), `password_resets`
  (`auth.py`/`routes.js`), `ai_usage` (`ai_quota.py`). Dates confirmées BSON
  (`new Date()` côté Express, `datetime` UTC côté FastAPI).

### Étape 1 — Implémentation (additive, aucun document modifié)
- `backend/app/schemas.py` (créé) : `ValidatorSpec` + `VALIDATOR_SPECS` pour
  `users`, `refresh_sessions`, `password_resets`, `ai_usage` ;
  `build_validator_command()` (`collMod`), `build_create_kwargs()`
  (`create_collection`), `ensure_validators(db, dry_run=)` →
  `{"created","modified","failed"}`. `validationLevel="moderate"`,
  `validationAction="error"`, aucun `additionalProperties` restrictif.
- `backend/scripts/ensure_validators_cli.py` (créé) : `--dry-run` (défaut) /
  `--apply`, garde `ping`, sortie JSON, code 1 si `failed`/injoignable.
  **Jamais exécuté au démarrage.**
- `backend/tests/test_schemas.py` (créé) : 7 tests hors-ligne avec un double de
  base de données (mongomock n'implémente **pas** `collMod`/`listCollections` ni
  l'option `validator` — contrainte confirmée expérimentalement).

### Étape 2 — Vérification (commandes réellement exécutées)
| Commande | Résultat mesuré |
| --- | --- |
| `pytest backend/tests/test_schemas.py -q` | **7 passed** |
| `pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **146 passed, 22 skipped, 0 failed** (+7) |
| `python scripts/check_secrets.py` | `Secret scan passed.` |

### Étape 3 — Documentation
- `backend/README.md` : section « Validation de schéma MongoDB (P3) ».
- `docs/AI_AUTOMATION_ROADMAP.md` : P3 + file de tâches mis à jour.

### Étape 4 — Blocage restant
L'exécution **live** (`ensure_validators_cli.py --apply`) nécessite
`MONGODB_URI` (absent en sandbox) : **non exécutée**, non revendiquée. Les index
restent eux aussi à appliquer en live (`ensure_indexes_cli.py --apply`).

## Session 19 — 2027-01-02

**Objectif (R2, priorité sécurité) :** rendre le flux **« mot de passe oublié »**
réellement livrable (envoi d'e-mail), sans dépendre d'un accès externe bloquant
et sans jamais exposer le jeton.

### Étape 0 — Audit / reprise
- Branche `version_cloud`, HEAD `99af52a`, arbre propre ; `git fetch` : aucun
  nouvel objet distant du propriétaire.
- Backlog : `R2` « aucun envoi e-mail (jeton non journalisé) » = seule action
  de priorité **sécurité/feature** réalisable sans accès externe (MongoDB/B2/
  Pinterest/IA restent bloqués ; Flutter SDK absent → non testable en sandbox).
- État mesuré avant modification : `.venv` **absent du sandbox** → recréé
  (`python -m venv .venv` + `pip install -r backend/requirements*.txt`)
  pour pouvoir exécuter la suite ; baseline re-mesurée **146 passed, 22 skipped**.

### Étape 1 — Implémentation (non bloquante, sûre par défaut)
- `backend/app/config.py` : réglages `mail_mode` (auto/smtp/outbox/disabled),
  `smtp_host/port/user/password/from/use_tls`, `app_base_url`.
- `backend/app/mailer.py` (créé) : `EmailMessage`,
  `DisabledEmailSender`/`OutboxEmailSender`/`SmtpEmailSender`,
  `get_email_sender()` (`auto` → SMTP **seulement** si `SMTP_HOST` fourni),
  `password_reset_message()` et `send_password_reset_email()`. Statut d'envoi
  non divulgué (`logger.warning` sans contenu) ; **jeton jamais journalisé**.
- `backend/app/routers/auth.py` : `forgot-password` construit et envoie le lien
  via le mailer ; réponse toujours générique (pas d'énumération de comptes).

### Étape 2 — Vérification (commandes réelles)
| Commande | Résultat mesuré |
| --- | --- |
| `pytest backend/tests/test_mailer.py backend/tests/test_auth_api.py -q` | **20 passed** |
| `pytest backend/tests -q` (`SPORT_ENERGY_TEST_MODE=mock`) | **157 passed, 22 skipped, 0 failed** (+11) |
| `python scripts/check_secrets.py` | `Secret scan passed.` |
| `flutter analyze` / `flutter test` | **non exécutés** (SDK absent ; 0 fichier Dart modifié) |

Les tests verrouillent : aucun envoi par défaut, outbox mémoire, construction
du sender selon l'environnement, envoi SMTP (client factice, STARTTLS + login),
**tolérance aux pannes réseau** (aucune exception remontée), et le flux
`forgot-password` de bout en bout (le jeton du lien correspond au hash stocké et
**n'apparaît pas** dans la réponse HTTP).

### Étape 3 — Documentation
`docs/INTEGRATIONS_STATUS.md` (§6 e-mail), `docs/EXTERNAL_SERVICES_CONFIGURATION.md`
(§6 SMTP + checklist), `server/env.example` (variables e-mail), `backend/README.md`
(section mailer), roadmap/log/rapport/backlog.

### Étape 4 — Reste à faire
Fournir `SMTP_*` + `APP_BASE_URL` pour l'envoi réel (non bloquant). Exécution
live MongoDB/B2 et tests Flutter/ADB restent hors sandbox.

