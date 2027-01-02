# Backend FastAPI — Sport Energy

API cible **Python FastAPI + MongoDB Atlas** (décision propriétaire Phase 1).
Express reste sur le port `3000` comme API de secours pendant toute la migration (Lot 4).

## Principes

- **MongoDB Atlas uniquement** : même base `sport_energy`, mêmes collections que Express.
- **Aucun secret versionné** : les identifiants sont lus depuis `server/.env` (déjà ignoré par Git).
- **Migration progressive** : chaque endpoint migré est validé par un test de parité avant bascule.
- **Pas de double écriture non contrôlée** : un seul service écrit par collection pendant la transition.
- **Mêmes contrats pour le client Flutter** : toutes les routes sont exposées sous `/api/...`,
  exactement comme Express. Le client peut pointer sur `http://<ip>:8000` sans changement de code.

## Lancer le serveur

```bash
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --app-dir backend
```

- Santé : `GET http://127.0.0.1:8000/api/v1/health` (alias conservé) et `GET /api/health`
- Documentation OpenAPI : `http://127.0.0.1:8000/api/v1/docs`
- Port surchargeable via `FASTAPI_PORT` (défaut `8000`).
- `EXPRESS_FALLBACK_URL` (optionnel, ex. `http://127.0.0.1:3000`) : les routes non encore
  migrées sont relayées automatiquement vers Express. Si vide → `404 {"error": "Route introuvable."}`.

## Tests

```bash
python backend/scripts/parity_check.py      # parité Express :3000 <-> FastAPI :8000 (santé + 13 endpoints publics)
python -m pytest backend/tests -q           # tests unitaires/intégration + parité live (skip si serveurs arrêtés)
```

Les tests d'intégration écrivent dans MongoDB Atlas avec des comptes de test uniques puis
nettoyent leurs documents (`cleanup_emails`).

### Mode hors-ligne (sans MongoDB Atlas)

Quand Atlas est injoignable (pare-feu, IP non autorisée, CI hors-ligne), la suite peut
s'exécuter sur une base en mémoire via `mongomock` :

```bash
# Depuis backend/
SPORT_ENERGY_TEST_MODE=mock python -m pytest -q       # bash
$env:SPORT_ENERGY_TEST_MODE="mock"; python -m pytest -q   # PowerShell
```

Ce mode remplace la couche d'accès aux données par `mongomock`, crée le compte admin
attendu par les tests et alimente le catalogue (`exercises`, `foods`, `videos`,
`feature_content`) depuis `data/processed/*`. Il valide la logique des API sans accès
réseau ; les tests de parité Express/FastAPI restent ignorés (serveurs requis).

## Consolidation des index MongoDB (P3)

Les index des collections les plus sollicitées (auth, sessions, nutrition, hydratation,
mesures, objectifs, CV, catalogue) sont déclarés dans `app/indexes.py`. La création est
**additive et idempotente** : aucun document n'est supprimé ni modifié.

```bash
python scripts/ensure_indexes_cli.py --dry-run   # liste les index manquants (aucune écriture)
python scripts/ensure_indexes_cli.py --apply     # crée les index manquants
```

Le CLI ne s'exécute **jamais** automatiquement au démarrage. Une erreur sur un index
(par ex. clé dupliquée bloquant un index unique) est consignée sans interrompre le reste.
Ne pas lancer `--apply` en production sans accord du propriétaire.

## Validation de schéma MongoDB (P3)

Les validateurs `$jsonSchema` des collections à contrat stable (`users`,
`refresh_sessions`, `password_resets`, `ai_usage`) sont déclarés dans `app/schemas.py`.
L'application est **additive et idempotente**, et **ne modifie aucun document** :

```bash
python scripts/ensure_validators_cli.py --dry-run   # liste les validateurs (aucune écriture)
python scripts/ensure_validators_cli.py --apply     # applique les validateurs
```

Une collection existante reçoit son schéma via `collMod`, une collection absente est
créée avec son validateur (`create_collection`). Le niveau `validationLevel="moderate"`
garantit que les documents existants non conformes restent lisibles et modifiables :
seules les nouvelles écritures sont vérifiées. Aucun `additionalProperties` restrictif
n'est utilisé → aucune écriture légitime existante n'est bloquée. Le CLI ne s'exécute
**jamais** automatiquement ; ne pas lancer `--apply` en production sans accord du propriétaire.

## E-mails transactionnels (R2)

L'envoi d'e-mails (réinitialisation de mot de passe) est isolé dans `app/mailer.py`.
Aucun envoi n'a lieu par défaut : le mode `auto` n'utilise SMTP **que** si `SMTP_HOST`
est fourni. Le jeton de réinitialisation n'est **jamais journalisé** ni renvoyé par l'API.

| `MAIL_MODE` | Comportement |
| --- | --- |
| `auto` (défaut) | SMTP si `SMTP_HOST` défini, sinon aucun envoi |
| `smtp` | envoi réel via `smtplib` (`SMTP_*`) |
| `outbox` | messages conservés en mémoire (tests / dev, aucun réseau) |
| `disabled` | aucun envoi |

```bash
MAIL_MODE=outbox pytest tests/test_mailer.py tests/test_auth_api.py -q
```

## Périmètre migré (Lot 4) — mêmes chemins, mêmes réponses que Express

| Module | Endpoints FastAPI | Notes |
| --- | --- | --- |
| 1. Auth & utilisateurs | `POST /api/auth/register`, `/login`, `/refresh`, `/logout`, `/logout-all`, `/update-password`, `/forgot-password`, `/reset-password` ; `GET /api/auth/me` ; `GET /api/users/directory` | JWT HS256 `JWT_EXPIRES_IN` (15m), refresh opaque haché SHA-256 en `refresh_sessions`, rotation + détection de réutilisation, révocation famille |
| 2. Rôles & profils | `GET /api/users`, `POST /api/users`, `PATCH /api/users/{id}/role`, `PATCH /api/users/{id}/status`, `DELETE /api/users/{id}` | Rôles assignables, alias admin, `isActive`, `bio`/`profileImage`/mensurations |
| 3. Exercices & bibliothèque | `GET /api/exercises`, `GET /api/exercises/{id}`, `GET /api/videos`, `GET /api/feature-content`, `GET /api/foods` | Limites bornées, filtres `q/category/equipment/difficulty/muscle`, pagination `limit/offset` |
| 4. Sessions & entraînements | `POST /api/sessions`, `GET /api/sessions` | Contrôle de propriété `athlete_id`, 409 identifiant déjà utilisé, upsert |
| 5. Repas & nutrition | `POST /api/meals`, `GET /api/meals` | Contrôle `userId`, `modelVersion` déterministe (`manual` par défaut) |
| 6. Hydratation | `POST /api/water`, `GET /api/water` | Validation `date YYYY-MM-DD` + `glasses >= 0`, upsert par jour |
| 7. Coach & programmes | `GET /api/users/directory?role=coach` | Pas d'endpoint Express dédié hors annuaire/rôles |
| 8. Nutritionniste & médecin | `GET /api/users/directory?role=nutritionist` | Pas d'endpoint Express dédié hors annuaire/rôles |
| 9. Administration & stats | `GET /api/ml/report`, `GET /api/health` | Rapport ML admin-only, health enrichi `ai`/`ml` |

Limiteurs de débit reproduits côté FastAPI (par IP) : login 10/min, register 30/h,
reset 5/min, directory 120/min, session 60/min, IA 30/min — réponse `429` + `Retry-After`.
Limite de corps 8 Mio → `413 {"error": "Charge utile trop volumineuse."}`.

## Hors périmètre Lot 4 (restent sur Express, relayés par le proxy de secours si configuré)

- Défis/équipes, messagerie, statistiques avancées.
- Les routes **IA** (`/ai/calories`, `/ai/ask`, `/ai/meal-analysis`), **nutrition**
  (`/nutrition/*`) et **publications** (`/publications*`) ont depuis été migrées
  vers FastAPI (Phase 9) et ne figurent plus dans ce périmètre résiduel. Toutes
  les routes métier Express disposent désormais d'un équivalent FastAPI natif ;
  le proxy ne sert plus que de filet de sécurité optionnel.

## Ordre de bascule prévu

1. FastAPI validé en parité sur les modules 1–9 (fait au Lot 4).
2. Lot 5 : validation finale (tests sécurité, Flutter, APK, appareil réel) + plan de bascule/rollback.
3. Bascule du client sur `:8000` avec `EXPRESS_FALLBACK_URL=http://127.0.0.1:3000`, puis retrait d'Express après validation propriétaire.
