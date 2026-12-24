# Rapport LOT 4 — Migration progressive Express → FastAPI (Phase 2)

**Branche** : `phase/2-fastapi-migration`
**Statut** : terminé — tous les tests au vert (pytest 35/35, parité live 21/21, parité script OK, non-régression Express OK)
**Principe respecté** : Express reste intact sur le port `3000` (API de secours), aucune donnée supprimée, aucun changement de schéma, aucun secret dans Git.

## 1. Résultat

FastAPI expose désormais **sous les mêmes chemins `/api/...` qu'Express** les 9 modules de la migration,
avec les mêmes contrats JSON, les mêmes codes HTTP, les mêmes messages d'erreur et les mêmes règles
d'accès. Le client Flutter peut pointer sur `http://<ip>:8000` sans aucune modification de code
(seule l'URL de base change).

Un **proxy de secours** (`EXPRESS_FALLBACK_URL`, optionnel) relaie automatiquement vers Express toute
route non encore migrée ; si la variable est vide, ces routes répondent `404 {"error": "Route introuvable."}`.

## 2. Modules migrés → endpoints (parité vérifiée)

| # | Module | Endpoints FastAPI (identiques Express) | Points de parité clés |
|---|---|---|---|
| 1 | Authentification | `POST /api/auth/register`, `/login`, `/refresh`, `/logout`, `/logout-all`, `/update-password`, `/forgot-password`, `/reset-password` ; `GET /api/auth/me` | JWT HS256 partagé (`JWT_EXPIRES_IN`), refresh opaque haché SHA-256 dans `refresh_sessions`, rotation, détection de réutilisation (révocation famille `reuse_detected`), `expiresIn` borné, `createdAt` ISO ms + `Z` |
| 2 | Utilisateurs & rôles | `GET /api/users/directory`, `GET /api/users`, `POST /api/users`, `PATCH /api/users/{id}/role`, `PATCH /api/users/{id}/status`, `DELETE /api/users/{id}` | Rôles auto-inscription (`Athlete`, `Coach`, `Nutritionniste`), rôles assignables, alias admin, `isActive: false` révoque les sessions, suppression de son propre compte refusée (400), `passwordHash` jamais exposé |
| 3 | Exercices & bibliothèque | `GET /api/exercises`, `GET /api/exercises/{id}`, `GET /api/videos`, `GET /api/feature-content`, `GET /api/foods` | `limit` borné à 200, `offset`, filtres `q` (insensible à la casse ``name``/``name_fr``/``category``), `category`, `equipment`, `difficulty`, `muscle` (regex sur `primary_muscles`/`secondary_muscles`), `primary=true`, `mapped=true`, tri `sort_order` |
| 4 | Sessions & entraînements | `POST /api/sessions`, `GET /api/sessions` | 401 sans jeton, 400 `id requis.`, 403 si `athlete_id`/`athleteId` ≠ utilisateur, 409 `Identifiant de séance déjà utilisé.`, upsert, `synced_at` ISO |
| 5 | Repas & nutrition | `POST /api/meals`, `GET /api/meals` | 403 si `userId` étranger, `modelVersion: "manual"` déterministe, `analyzedAt` ISO, tri `analyzedAt` desc |
| 6 | Hydratation | `POST /api/water`, `GET /api/water` | 400 `date YYYY-MM-DD et glasses valides requis.`, refus `glasses < 0`, upsert par jour, défaut `glasses: 0` |
| 7 | Coach & programmes | `GET /api/users/directory?role=coach` | Aucun endpoint Express dédié hors annuaire/rôles (couvert par module 2) |
| 8 | Nutritionniste & médecin | `GET /api/users/directory?role=nutritionist` | Aucun endpoint Express dédié hors annuaire/rôles (couvert par module 2) |
| 9 | Administration & statistiques | `GET /api/ml/report`, `GET /api/health` | Rapport ML admin-only (`401`/`403`/`200`/`404`), health enrichi `ai` (`configured`, `model`) et `ml`, mêmes compteurs `collections` |

### Comportements transverses reproduits

- **Limiteurs de débit par IP** (mémoire processus, même fenêtre qu'Express) : login 10/min, register 30/h,
  reset mot de passe 5/min, annuaire 120/min, sessions 60/min, IA 30/min → `429` + en-tête `Retry-After`.
- **Limite de corps 8 Mio** → `413 {"error": "Charge utile trop volumineuse."}`.
- **JSON invalide** → `400 {"error": "JSON invalide."}` ; validation Pydantic → `400 {"error": "Requête invalide."}`.
- **Sémantique JS reproduite** : coercition `Number()` (`js_number`), `String(x || '')` (`to_str`),
  `Date.toISOString()` (`iso_js`, millisecondes + `Z`).
- **Sérialisation** : `_id` et `passwordHash` retirés, `id` ajouté sur les documents catalogues,
  filtres Mongo identiques (y compris les regex insensibles à la casse).
- **Interopérabilité croisée** : un jeton émis par FastAPI est accepté par Express et inversement
  (même `JWT_SECRET`, même collection `refresh_sessions`) — testé de bout en bout, y compris
  la rotation et la révocation croisées.

### Constat sur le jeu de données catalogue

Les données catalogue en base sont en **anglais** (`name`, `category: strength/chest/arms/...`,
`difficulty: debutant/intermediaire/avance`, muscles `pectoralis_major`, `rectus_abdominis`, ...).
La recherche `q` porte sur `name`/`name_fr`/`category` et la recherche `muscle` est une regex :
les tests utilisent donc `q=press`, `muscle=pectoralis`, `category=strength&difficulty=debutant`
(comportement identique Express/FastAPI, aucune donnée modifiée).

### Hors périmètre Lot 4 (restent sur Express)

Routes IA / OpenRouter, publications sociales, défis/équipes, messagerie, statistiques avancées.
Elles sont accessibles via le proxy de secours si `EXPRESS_FALLBACK_URL` est configuré.

## 3. Changement de schéma

**Aucun.** FastAPI lit et écrit exactement les mêmes collections et documents qu'Express :
`users`, `refresh_sessions`, `password_resets`, `sessions`, `meal_logs`, `water_tracking`,
`exercises`, `videos`, `foods`, `feature_content`, et lit `data/processed/ml_report.json` pour le rapport ML.
Aucun index, aucune migration, aucune double écriture.

## 4. Fichiers créés / modifiés

### Backend FastAPI — créés

| Fichier | Rôle |
|---|---|
| `backend/app/errors.py` | Exception `ApiError` + handlers (`{"error": ...}`, 404 `Route introuvable.`, 400 JSON invalide, 500 générique) |
| `backend/app/serialization.py` | Conversions JS→Python (`iso_js`, `js_number`, `to_str`), `ok()`, `with_id`, clamp `limit/offset`, lecture corps 8 Mio |
| `backend/app/security.py` | bcrypt, JWT HS256, `session_payload`, `public_user`, dépendances `require_user` / `require_roles` |
| `backend/app/tokens.py` | Refresh tokens : génération, hachage SHA-256, sessions, rotation, révocation famille, détection de réutilisation |
| `backend/app/ratelimit.py` | Limiteurs par IP (login, register, reset, directory, session, IA) + `Retry-After` |
| `backend/app/routers/auth.py` | Module 1 — 9 endpoints `/api/auth/*` |
| `backend/app/routers/users.py` | Modules 2/7/8 — annuaire, CRUD utilisateurs, rôles, statut |
| `backend/app/routers/catalog.py` | Module 3 — exercices, vidéos, feature-content, aliments |
| `backend/app/routers/health_data.py` | Modules 4/5/6 — sessions, repas, hydratation |
| `backend/app/routers/admin.py` | Module 9 — rapport ML admin |
| `backend/app/routers/proxy.py` | Relais optionnel vers Express pour les routes non migrées |

### Backend FastAPI — modifiés

| Fichier | Nature |
|---|---|
| `backend/app/config.py` | Lecture `server/.env` (MongoDB, JWT, refresh, OpenRouter, `EXPRESS_FALLBACK_URL`), `cors_origin_list` |
| `backend/app/db.py` | `tz_aware=True` pour un ISO identique à Express |
| `backend/app/routers/health.py` | Health enrichi (`ai`, `ml`) + mêmes compteurs `collections` |
| `backend/app/main.py` | Montage de tous les routeurs sous `/api`, `/api/v1/health` conservé, proxy en dernier, handlers d'erreurs, version `0.2.0` |
| `backend/requirements.txt` | Ajout `bcrypt==4.2.1`, `PyJWT==2.10.1`, `httpx==0.28.1` |
| `backend/scripts/parity_check.py` | Compare santé + 13 endpoints publics Express ↔ FastAPI |
| `backend/README.md` | Périmètre migré, endpoints, proxy de secours, commandes de test |

### Tests — créés

| Fichier | Contenu |
|---|---|
| `backend/tests/conftest.py` | Fixtures `client` (TestClient + reset limiteurs), `settings`, `admin_credentials` |
| `backend/tests/helpers.py` | Inscription unique, en-tête auth, connexion admin, nettoyage des comptes de test |
| `backend/tests/test_auth_api.py` | 9 tests : validation, rôles + stockage session, login/me/compte désactivé/jeton expiré, rotation + réutilisation, logout/logout-all, update-password, forgot/reset, admin CRUD + annuaire, rate limit + 413 |
| `backend/tests/test_health_data_api.py` | 2 tests : sessions (propriété, conflit, upsert), repas + hydratation (propriété, validation) |
| `backend/tests/test_catalog_api.py` | 3 tests : exercices/vidéos, foods/feature-content, rapport ML admin-only |
| `backend/tests/test_cross_server_parity.py` | 13 endpoints publics en parité live, alias `/api/v1/health`, interopérabilité croisée des jetons Express ↔ FastAPI |

Aucun fichier Express, Flutter ou schéma n'a été modifié dans ce lot.

## 5. Tests exécutés et résultats

| Test | Commande | Résultat |
|---|---|---|
| pytest complet (unitaire + intégration Atlas + parité live) | `python -m pytest backend/tests -q` | **35 passed**, 0 failed, 1 warning (dépréciation Starlette tierce) |
| Parité live détaillée | `python -m pytest backend/tests/test_cross_server_parity.py backend/tests/test_health_parity.py -v` | **21 passed** (13 endpoints publics identiques octet pour octet hors `timestamp/service/runtime`, alias v1, interop jetons) |
| Script de parité | `python backend/scripts/parity_check.py` | `PARITY OK - collections {"exercises": 958, "foods": 3554, "videos": 120, "publications": 0, "users": 10, "featureContent": 1039} - 13 endpoints publics identiques` |
| Non-régression Express — smoke | `npm run smoke` | **33/33 passed** |
| Non-régression Express — sécurité | `npm run security:test` | **37 passed, 0 failed** |
| Non-régression Express — refresh | `npm run refresh:test` | **30 passed, 0 failed** (relancé après fenêtre anti-bruteforce de 60 s) |

Note opérationnelle : `security:test` puis `refresh:test` enchaînés déclenchent le limiteur de
connexion (10/min) — attendre 60 s entre les deux, comme avant.

## 6. Risques et points d'attention

| Risque | Niveau | Mitigation |
|---|---|---|
| Limiteurs en mémoire (non partagés entre instances/processus) | Faible (mono-instance) | Acceptable en dev/transition ; à déplacer vers un stockage partagé si plusieurs workers en production |
| Proxy de secours non configuré par défaut | Faible | Sans `EXPRESS_FALLBACK_URL`, routes non migrées → 404 explicite ; Express reste disponible sur `:3000` |
| Routeurs IA / social / défis non migrés | Faible | Hors périmètre Lot 4 ; proxy ou Express en attendant |
| Duplication temporaire de logique Express/FastAPI | Moyen (dette de transition) | Express gelé comme référence ; retrait seulement après validation propriétaire (Lot 5) |
| Tests d'intégration écrivant sur Atlas | Faible | Comptes uniques `fapi-test-*@sportenergy.test` + `cleanup_emails` en `finally` |
| Bcrypt Python vs bcryptjs (compatibilité des hachages) | Vérifié | Les hachages `$2b$` créés par bcryptjs sont relus par bcrypt Python (test interop) et inversement |

## 7. Plan de rollback (Lot 4)

- **Aucune donnée touchée** : aucun script de migration exécuté, aucun schéma modifié → rollback
  purement logiciel.
- `git revert <commit Lot 4>` ou retour sur le commit `165571f` : FastAPI revient au socle Lot 1–2,
  Express et Flutter continuent de fonctionner sans changement.
- Si une bascule Flutter vers `:8000` avait été tentée : repointer `MONGO_API_URL` / URL de base
  sur `http://<ip>:3000` (Express) suffit, aucune reprise de données nécessaire.

## 8. État Phase 2

- Lot 1 (préparation/sauvegarde) : terminé.
- Lot 2 (driver MongoDB 7) : terminé.
- Lot 3 (refresh tokens Express + Flutter) : terminé et validé sur appareil réel.
- Lot 4 (migration FastAPI modules 1–9, étapes 1 à 7 du plan) : **terminé**.
- Lot 5 (validation finale : suite complète, Flutter analyze/test, build APK, test appareil réel
  avec bascule éventuelle sur FastAPI, plan de bascule/rollback définitif) : **à démarrer**.
