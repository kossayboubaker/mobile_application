# Architecture — Sport Energy

> État vérifié au commit courant de la branche `version_cloud`. Ce document décrit
> l'architecture **réelle** telle qu'implémentée dans le dépôt. Aucune donnée de
> secret n'y figure ; les valeurs d'environnement sont référencées par leur nom.

---

## 1. Vue d'ensemble

Sport Energy est composé d'une application mobile **Flutter** et de **deux
backends** qui partagent la même base **MongoDB Atlas** :

- **FastAPI** (`backend/app`, Python 3.12) : passerelle principale, écoute
  `:8000`, expose `/api/*`. C'est la cible de migration.
- **Express** (`server/src`, Node.js) : API historique de référence, écoute
  `:3000`. Conservée comme **API de secours** pour les routes non encore
  migrées.

```text
        ┌────────────────────────────┐
        │      Flutter (mobile)      │  --dart-define=MONGO_API_URL
        │  lib/ (pages, services,    │
        │  providers, models)        │
        └──────────────┬─────────────┘
                       │ REST /api/*
                       ▼
        ┌────────────────────────────┐     EXPRESS_FALLBACK_URL     ┌──────────────────────┐
        │     FastAPI gateway :8000  │ ───── proxy (filet de ───────▶│  Express API :3000    │
        │  backend/app/routers/*      │       sécurité optionnel)     │  server/src/routes.js │
        └──────────────┬─────────────┘                               └───────────┬──────────┘
                       │ PyMongo                                                  │ mongodb driver
                       ▼                                                          ▼
        ┌──────────────────────────────────────────────────────────────────────────────┐
        │                         MongoDB Atlas — base `sport_energy`                     │
        └──────────────────────────────────────────────────────────────────────────────┘

        Médias : Backblaze B2 (S3-compatible)      IA : OpenRouter (repli déterministe)
        Pinterest : métadonnées seules (aucune copie non autorisée)
```

---

## 2. Couche mobile (Flutter / Dart)

| Élément | Détail |
| --- | --- |
| SDK | Dart `^3.9.2` (`pubspec.yaml`) |
| État | `Provider` (`lib/providers/`) |
| Persistance locale | SQLite via `lib/services/database_helper.dart` (+ Web `sqflite_sw.js`) |
| Accès API | `lib/services/mongo_api_service.dart` (URL configurable `--dart-define=MONGO_API_URL`) |
| Sécurité jeton | `flutter_secure_storage` via `lib/services/token_storage.dart` |
| Thème | `lib/theme/sport_energy_*` (design system « Sport Energy ») |

Organisation : `lib/pages/` (UI par rôle : athlete, coach, nutritionist, admin,
diet, workout, ai…), `lib/services/` (accès données + API), `lib/models/`,
`lib/widgets/`, `lib/routes/app_routes.dart`.

Rôles applicatifs : **Athlete**, **Coach**, **Nutritionniste**, **Administrateur**
(`lib/constants/app_roles.dart`).

---

## 3. Backend FastAPI (passerelle principale)

Point d'entrée : `backend/app/main.py` → `create_app()`. Les routeurs sont montés
sous le préfixe `/api` (contrats identiques à Express pour compatibilité Flutter).

### 3.1 Routeurs

| Routeur (`backend/app/routers/`) | Domaine | Préfixe |
| --- | --- | --- |
| `health.py` | Santé du service + ping base | `/api`, `/api/v1` |
| `auth.py` | Inscription, connexion, refresh, mots de passe | `/api` |
| `users.py` | Annuaire + gestion des comptes (admin) | `/api` |
| `catalog.py` | Exercices, vidéos, contenus, aliments CIQUAL | `/api` |
| `health_data.py` | Séances, repas, hydratation | `/api` |
| `admin.py` | Rapport ML | `/api` |
| `media.py` | Bibliothèque média cloud (`router` + `admin_router`) | `/api` |
| `athlete_profile.py` | Profil athlète | `/api` |
| `athlete_measurements.py` | Mesures corporelles | `/api` |
| `athlete_goals.py` | Objectifs fitness | `/api` |
| `athlete_classification.py` | Activité + classification athlète | `/api` |
| `athlete_programs.py` | Moteur de programme adaptatif (règles) | `/api` |
| `athlete_analytics.py` | Analytique avancée (+ export CSV) | `/api` |
| `athlete_cv.py` | Computer Vision & anatomie 3D | `/api` |
| `ai.py` | IA (calories, ask, meal-analysis) + nutrition (search, barcode) | `/api` |
| `publications.py` | Flux social (publications, likes, commentaires) | `/api` |
| `proxy.py` | Attrape-tout de secours vers Express | `/` |

Ordre d'enregistrement important : tous les routeurs spécifiques sont inclus
**avant** le routeur attrape-tout `proxy.py` (`main.py`).

### 3.2 Services métier (`backend/app/services/`)

- `ai_service.py` / `ai_provider.py` / `ai_interfaces.py` : RAG catalogue +
  CIQUAL, appel fournisseur optionnel, repli déterministe.
- `ai_quota.py` : quota journalier (UTC) par utilisateur (`ai_usage`), repli IP.
- `nutrition_service.py` : calcul calorique CIQUAL déterministe, recherche
  `foods`, recherche Open Food Facts (`barcode_lookup`).
- `text_utils.py` : tokenisation/normalisation partagées.
- `media_*` : catalogue média, migration, stockage, jetons de lecture.

### 3.3 Sécurité & accès

- `backend/app/security.py` : `get_optional_user`, `require_user`,
  `require_roles(*roles)` (rôles admin reconnus : `Administrator`, `Admin`,
  `Superuser`).
- `backend/app/ratelimit.py` : limiteurs par IP en mémoire (`ai_rate_limit`,
  `login_rate_limit`, `register_rate_limit`, `password_reset_rate_limit`,
  `directory_rate_limit`, `session_rate_limit`, `media_*`).
- `backend/app/errors.py` : gestionnaire d'exceptions → enveloppe `{"error": ...}`.
- `backend/app/serialization.py` : enveloppe `ok(...)`, lecture de corps JSON,
  `MAX_BODY_BYTES`, `EMAIL_RE`.

### 3.4 Configuration (`backend/app/config.py`)

`Settings` (Pydantic) lit `server/.env` (non versionné). Champs principaux :
`mongodb_uri`, `mongodb_db`, `fastapi_port`, `cors_origins`, `jwt_secret`,
`jwt_expires_in`, `refresh_token_ttl_days`, `openrouter_*`,
`express_fallback_url`, `admin_email`, `admin_password`, `ai_daily_quota_*`,
`media_*` (B2). Toutes les valeurs par défaut sont sûres (stockage média
désactivé, aucun identifiant).

---

## 4. Backend Express (API de secours)

- Entrée : `server/src/server.js`, routes : `server/src/routes.js`.
- Configuration : `server/src/config.js` (`MONGODB_URI`, `MONGODB_DB`,
  `JWT_SECRET`, `ADMIN_*`, `OPENROUTER_*`, `ENABLE_DEMO_ACCOUNTS`, …).
- Auth : `server/src/auth.js`, jetons : `server/src/tokens.js`.

Routes Express **migrées** vers FastAPI (plus proxifiées) :

| Méthode | Chemin | État FastAPI |
| --- | --- | --- |
| GET | `/publications` | migré (`publications.py`) |
| POST | `/publications` | migré (`publications.py`) |
| POST | `/publications/:id/like` | migré (`publications.py`) |
| GET | `/publications/:id/comments` | migré (`publications.py`) |
| POST | `/publications/:id/comments` | migré (`publications.py`) |
| DELETE | `/publications/:id` | migré (`publications.py`) |

Toutes les routes métier Express (catalogue, auth, users, sessions/meals/water,
publications, IA calories/ask/**meal-analysis**, nutrition) ont désormais un
équivalent FastAPI natif. `POST /ai/meal-analysis` identifie les aliments d'une
photo via le fournisseur vision (OpenRouter) et renvoie `503` explicite si la
clé vision est absente — aucune valeur calorique n'est produite par cette route.
Le flux social (`/publications*`) est servi nativement par `publications.py`
(liste, création, likes, commentaires, suppression) avec `get_optional_user` /
`require_user`.

### 4.1 Proxy de secours (`backend/app/routers/proxy.py`)

- Activé **uniquement** si `EXPRESS_FALLBACK_URL` est défini ; sinon route
  inconnue → `404 {"error": "Route introuvable."}`.
- Transmet méthode, corps (≤ `MAX_BODY_BYTES`, sinon `413`), en-têtes
  `authorization`/`content-type`/`accept`.
- Timeouts : connexion 4 s, lecture 90 s → `504` (timeout) ou `502`
  (indisponibilité) avec message générique.
- Exclu du schéma OpenAPI (`include_in_schema=False`).

---

## 5. Base de données MongoDB

- Accès direct PyMongo : `backend/app/db.py` (`get_client` lève `RuntimeError`
  si `MONGODB_URI` est vide ; `serverSelectionTimeoutMS=5000`).
- Base : `sport_energy` (`MONGODB_DB`).
- Index : `backend/app/indexes.py` (jamais appliqués automatiquement ; CLI
  `backend/scripts/ensure_indexes_cli.py --dry-run|--apply`).
- Mode test hors-ligne : `SPORT_ENERGY_TEST_MODE=mock` remplace le client par
  `mongomock` (aucune connexion réseau).
- Détail complet : voir [DATABASE_DOCUMENTATION.md](./DATABASE_DOCUMENTATION.md).

---

## 6. Médias (bibliothèque hybride)

- **Backblaze B2** (S3-compatible) : stockage des médias autorisés ; identifiants
  absents → câblage live désactivé (`media_storage_enabled=false` par défaut).
- **Pinterest** : source de **métadonnées uniquement** (aucune copie /
  republication non autorisée). Import en `dry_run` par défaut.
- Servi par `backend/app/routers/media.py` (catalogue, `playback` signé,
  `thumbnail`, `stream/{token}`, administration média).
- Détails : `docs/cloud-media/*`, `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.

---

## 7. Intelligence artificielle

- Fournisseur optionnel **OpenRouter** (`openrouter_api_key`, `openrouter_model`,
  `openrouter_vision_model`, `openrouter_base_url`). La clé reste **serveur** ;
  le mobile n'appelle jamais le fournisseur directement.
- Repli **déterministe** local si le fournisseur est indisponible
  (`AiProviderError` → réponse locale sourcée sur le catalogue/CIQUAL).
- Quotas journaliers par utilisateur + limiteur par IP.
- Voir `AI_FEATURES_TECHNICAL_REFERENCE.md`.

---

## 8. Flux d'authentification

1. `POST /api/auth/register` ou `/api/auth/login` → `{ user, accessToken, refreshToken }`.
2. Le client stocke le jeton dans `flutter_secure_storage` (`TokenStorage`).
3. Accès aux routes protégées via en-tête `Authorization: Bearer <accessToken>`.
4. Sur `401`, le client appelle `POST /api/auth/refresh` (rotation du refresh
   token opaque, `refresh_sessions` en base).
5. `POST /api/auth/logout` (token courant) ou `/auth/logout-all` (toutes les
   sessions). Le changement de mot de passe révoque toutes les sessions.

JWT : HS256 (`jwt_secret`, `jwt_expires_in` par défaut `15m`). Refresh opaque de
`refresh_token_ttl_days` (30) jours, stocké **haché** (`tokenHash`).

---

## 9. Modes d'exécution

| Mode | Base | Usage |
| --- | --- | --- |
| Développement / tests hors-ligne | `mongomock` (`SPORT_ENERGY_TEST_MODE=mock`) | `pytest backend/tests` — aucune connexion réseau |
| Développement live | MongoDB Atlas via `server/.env` | `/api/health` vérifie la connexion réelle |
| Secours | Express `:3000` via `EXPRESS_FALLBACK_URL` | filet de sécurité optionnel (aucune route métier résiduelle) |

---

## 10. Renvois

- Routes et statuts HTTP : [API_DOCUMENTATION.md](./API_DOCUMENTATION.md)
- Base, collections, index : [DATABASE_DOCUMENTATION.md](./DATABASE_DOCUMENTATION.md)
- Accès externes à fournir : [docs/EXTERNAL_SERVICES_CONFIGURATION.md](./docs/EXTERNAL_SERVICES_CONFIGURATION.md)
- Diagnostic connexion base : [docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md](./docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md)
- Mise en service : [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)
