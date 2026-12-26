# Deployment Guide — Sport Energy

> Procédure de mise en service (développement local, CI, production). Aucune
> valeur de secret. Les accès à fournir sont listés dans
> [docs/EXTERNAL_SERVICES_CONFIGURATION.md](./docs/EXTERNAL_SERVICES_CONFIGURATION.md).

---

## 1. Prérequis

| Composant | Version / remarque |
| --- | --- |
| Python | 3.12 (FastAPI, backend) |
| Node.js | ≥ 20 (`server/package.json`) |
| Flutter / Dart | SDK Dart `^3.9.2` (mobile) |
| MongoDB | Cluster Atlas (URI `mongodb+srv://…`) — base `sport_energy` |
| Accès optionnels | OpenRouter (IA), Backblaze B2 (média), Pinterest (métadonnées) |

---

## 2. Configuration (variables d'environnement)

Copier le modèle **`server/env.example`** vers **`server/.env`** (ignoré par
Git) et renseigner les valeurs. Variables **obligatoires** :

| Variable | Rôle | Secret |
| --- | --- | --- |
| `MONGODB_URI` | Chaîne de connexion Atlas (utilisateur applicatif `readWrite` sur `sport_energy`) | **oui** |
| `MONGODB_DB` | Nom de base (défaut `sport_energy`) | non |
| `JWT_SECRET` | Signature JWT (**≥ 16 caractères**, **≥ 32 en production**) | **oui** |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | Compte admin initial (seed) | **oui** (mdp) |

Variables **optionnelles** (repli sûr si absentes) : `PORT`, `FASTAPI_PORT`,
`CORS_ORIGINS`, `JWT_EXPIRES_IN`, `REFRESH_TOKEN_TTL_DAYS`,
`OPENROUTER_*`, `EXPRESS_FALLBACK_URL`, `AI_DAILY_QUOTA_*`, `MEDIA_*`.

> Ne jamais committer `server/.env`. Le scan `scripts/check_secrets.py` (CI
> `.github/workflows/secret-scan.yml`) doit rester vert.

---

## 3. Base de données (MongoDB Atlas)

1. Créer/autoriser l'IP de l'environnement dans **Network Access**.
2. Créer un utilisateur applicatif **Database Access** (`readWrite` sur
   `sport_energy` uniquement).
3. Index (additif, non destructif) — **jamais exécuté au démarrage** :
   ```bash
   python backend/scripts/ensure_indexes_cli.py --dry-run   # aperçu
   python backend/scripts/ensure_indexes_cli.py --apply     # création
   ```
4. Vérifier la connexion : `GET /api/health` doit renvoyer `ok=true`,
   `dbConnected=true`. Sinon voir
   [docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md](./docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md).

---

## 4. Backend FastAPI (passerelle principale)

```bash
python -m venv .venv && . .venv/bin/activate
pip install -r backend/requirements.txt
uvicorn backend.app.main:app --host 0.0.0.0 --port 8000
```

- OpenAPI : `http://localhost:8000/api/v1/docs`
- Santé : `http://localhost:8000/api/health`

---

## 5. Backend Express (API de référence / secours)

```bash
cd server
npm ci
npm run seed     # catalogue (exercices, CIQUAL, vidéos, contenus) + admin
npm start        # http://localhost:3000
```

Pour activer le relais des routes non migrées depuis FastAPI, définir :
```
EXPRESS_FALLBACK_URL=http://127.0.0.1:3000
```

---

## 6. Application Flutter

```bash
flutter pub get
# Cibler la passerelle FastAPI :
flutter run --dart-define=MONGO_API_URL=http://<ip-hote>:8000
```

- Émulateur Android : `10.0.2.2:8000` ; téléphone physique : IP Wi-Fi du PC
  (voir section « Téléphone Android réel » du `README.md`).
- Web : `flutter run -d chrome` (attention CORS : définir `CORS_ORIGINS`).

---

## 7. Tests (voir TEST_REPORT.md pour les résultats mesurés)

```bash
# Backend — hors-ligne (mongomock, aucune connexion réseau)
SPORT_ENERGY_TEST_MODE=mock python -m pytest backend/tests -q

# Express — fumée + sécurité
cd server && npm run smoke && npm run security:test

# Flutter
flutter analyze && flutter test

# Sécurité (secrets)
python scripts/check_secrets.py
```

---

## 8. CI

- `.github/workflows/secret-scan.yml` : scan des secrets à chaque push/PR.

---

## 9. Production — points de vigilance

- **HTTPS obligatoire** (le manifeste Android de debug autorise le HTTP local
  uniquement). Servir l'API derrière TLS.
- `JWT_SECRET` ≥ 32 caractères, distinct par environnement ; rotation planifiée.
- `ENABLE_DEMO_ACCOUNTS=false` (défaut) et aucun mot de passe par défaut.
- `CORS_ORIGINS` restreint aux origines réelles.
- Clés fournisseur IA et identifiants B2 **côté serveur uniquement** ; jamais
  exposés au client mobile.
- Ne pas exécuter `ensure_indexes_cli.py --apply` sur la production sans accord.

---

## 10. Limites connues / blocages externes

| Élément | État |
| --- | --- |
| MongoDB live (Atlas) | à configurer (`MONGODB_URI`) — voir diagnostic |
| Backblaze B2 | identifiants non fournis → upload/serving désactivés |
| Pinterest | identifiants non fournis → métadonnées en `dry_run` |
| Fournisseur IA | clé/crédits non fournis → repli déterministe |
| Build APK/Web de production | non exécuté dans ce dépôt à ce stade |

---

## 11. Renvois

- [ARCHITECTURE.md](./ARCHITECTURE.md) · [API_DOCUMENTATION.md](./API_DOCUMENTATION.md) ·
  [DATABASE_DOCUMENTATION.md](./DATABASE_DOCUMENTATION.md) ·
  [TEST_REPORT.md](./TEST_REPORT.md) ·
  [PROJECT_COMPLETION_REPORT.md](./PROJECT_COMPLETION_REPORT.md)
