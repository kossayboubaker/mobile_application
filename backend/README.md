# Backend FastAPI — Sport Energy

Socle de la cible backend **Python FastAPI + MongoDB Atlas** (décision propriétaire Phase 1).
Express reste l'API de référence sur le port `3000` pendant toute la migration.

## Principes

- **MongoDB Atlas uniquement** : même base `sport_energy`, mêmes collections que Express.
- **Aucun secret versionné** : les identifiants sont lus depuis `server/.env` (déjà ignoré par Git).
- **Migration progressive** : chaque endpoint migré est validé par un test de parité avant bascule.
- **Pas de double écriture non contrôlée** : un seul service écrit par collection pendant la transition.

## Lancer le socle

```bash
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --app-dir backend
```

- Santé : `GET http://127.0.0.1:8000/api/v1/health`
- Documentation OpenAPI : `http://127.0.0.1:8000/api/v1/docs`
- Port surchargeable via `FASTAPI_PORT` (défaut `8000`).

## Tests

```bash
python backend/scripts/parity_check.py      # parité Express :3000 <-> FastAPI :8000
python -m pytest backend/tests -q           # ignoré si l'un des services n'est pas lancé
```

## Périmètre actuel (Phase 1 — préparation technique)

- `GET /api/v1/health` : parité de lecture avec `GET /api/health` d'Express
  (`ok`, `dbConnected`, `database`, compteurs `collections`).
- CORS restrictif aligné sur `CORS_ORIGINS` (les clients mobiles sans `Origin` restent acceptés).

## Ordre de migration prévu (Phases suivantes, sur validation du propriétaire)

1. Lecture catalogue : `exercises`, `foods`, `nutrition`, `videos`, `feature-content`.
2. Authentification JWT et endpoints utilisateur (mêmes règles d'accès que la Phase 1 sécurité).
3. Écritures santé (sessions, meals, water) puis publications sociales.
4. Provider IA local/déterministe, puis retrait d'Express après parité complète.
