# Diagnostic connectivité MongoDB — Sport Energy

> Explication de l'écart observé entre les suites automatisées (vertes) et le
> contrôle réel `/api/health` (`ok=false`, `dbConnected=false`,
> `ServerSelectionTimeoutError`). Aucune valeur de secret (URI, utilisateur,
> mot de passe, hôte complet) n'est présente dans ce document.

Sessions concernées : 11 (rédaction), complémentaire aux Sessions 01–10.

---

## 1. Symptôme rapporté

| Contrôle | Résultat |
| --- | --- |
| `flutter analyze` / `flutter test` | verts (0 issue / suite verte) |
| `python -m pytest backend/tests -q` (mode `mock`) | verts (0 échec) |
| `GET /api/health` (service réel) | `ok=false`, `dbConnected=false`, `ServerSelectionTimeoutError` |

Conclusion : **la différence est normale et sans contradiction.** Les tests
n'exercent jamais MongoDB Atlas ; `/api/health` interroge la base réelle.

---

## 2. Cause racine

### 2.1 Les tests automatisés n'utilisent pas la base réelle

`backend/tests/conftest.py` active, uniquement quand
`SPORT_ENERGY_TEST_MODE=mock`, une **base en mémoire** (`mongomock`) :

```python
_app_db.get_client = lambda: _mock_client   # remplace le client PyMongo
_app_db.close_client = lambda: None
```

Aucune connexion réseau n'est donc tentée. La suite peut être **100 % verte
même si Atlas est totalement injoignable** (pare-feu, IP non autorisée,
credentials invalides, DNS, etc.).

### 2.2 `/api/health` interroge réellement la base

`backend/app/routers/health.py` appelle `get_db()` puis `db.command("ping")`.
Toute défaillance est convertie en réponse **503** :

```json
{ "ok": false, "dbConnected": false, "uriConfigured": <bool>,
  "error": "Base de données indisponible.", "detail": "<TypeError>", "hint": "..." }
```

### 2.3 Les deux environnements produisent le même 503, pour deux raisons distinctes

| Environnement | `MONGODB_URI` | Exception | Interprétation |
| --- | --- | --- | --- |
| **Cloud/sandbox** (ici) | **absent** (`server/.env` non présent) | `RuntimeError: MONGODB_URI est requis.` | Base **non configurée** |
| **Poste local propriétaire** | présent | `ServerSelectionTimeoutError` | Base **configurée mais injoignable** |

`server/.env` est **volontairement non versionné** (`.gitignore` : `.env`,
`.env.*`) : le sandbox ne peut donc pas le lire, et ne peut pas se connecter à
Atlas.

Le champ `uriConfigured` (ajouté en Session 11) permet de **distinguer** ces deux
cas sans exposer la moindre valeur d'URI.

---

## 3. Comment vérifier (commandes réelles, sans secret)

```bash
# 1) Vérifier la présence et les clés (sans afficher les valeurs)
cd /workspace
ls -la server/.env                       # présent sur poste local, absent en cloud
grep -c '^MONGODB_URI=' server/.env      # 1 attendu (n'affiche pas la valeur)

# 2) Diagnostic settings (booléens uniquement)
cd backend
python - <<'PY'
import sys; sys.path.insert(0, '.')
from app.config import get_settings
s = get_settings()
print('mongodb_uri_configured:', bool(s.mongodb_uri))
print('uri_is_srv:', s.mongodb_uri.startswith('mongodb+srv://'))
print('db_name:', s.mongodb_db)
PY

# 3) Prolonger le délai de sélection pour lire l'erreur réelle
python - <<'PY'
import sys; sys.path.insert(0, '.')
from pymongo import MongoClient
from app.config import get_settings
s = get_settings()
if not s.mongodb_uri:
    print('MONGODB_URI absent -> base non configurée'); raise SystemExit
try:
    MongoClient(s.mongodb_uri, serverSelectionTimeoutMS=8000).admin.command('ping')
    print('ping: OK')
except Exception as e:
    print('ping KO:', type(e).__name__)   # ex. ServerSelectionTimeoutError
PY

# 4) Contrôle de santé HTTP du service lancé
curl -s http://127.0.0.1:8000/api/health
```

Interprétation de `detail` :

| `detail` | Signification | Action |
| --- | --- | --- |
| `RuntimeError` + `uriConfigured=false` | Base non configurée | Définir `MONGODB_URI` |
| `ServerSelectionTimeoutError` + `uriConfigured=true` | Base configurée mais non joignable | IP allowlist / réseau / credentials |
| `OperationFailure` | Authentification/permissions | Vérifier utilisateur + rôle DB |

---

## 4. Résolution (actions propriétaire — aucun secret dans le dépôt)

1. **Créer `server/.env`** (sur le poste local/service, jamais committé) avec :
   - `MONGODB_URI` : chaîne SRV d'un utilisateur **least-privilege** sur la base
     `sport_energy` ;
   - `MONGODB_DB=sport_energy`.
2. **MongoDB Atlas → Network Access** : autoriser l'IP de l'environnement
   d'exécution (ou un accès restreint). Ne pas ouvrir `0.0.0.0/0` en production.
3. **Atlas → Database Access** : rôle limité en lecture/écriture sur
   `sport_energy` (pas d'`atlasAdmin`).
4. Optionnel : `EXPRESS_FALLBACK_URL` si le proxy de secours Express doit rester
   actif.
5. Redéployer / redémarrer le service backend, puis vérifier

   ```bash
   curl -s http://127.0.0.1:8000/api/health   # attendu: ok=true, dbConnected=true
   ```

6. (Optionnel, additif) appliquer les index des chemins chauds :
   `python backend/scripts/ensure_indexes_cli.py --apply` (jamais automatique).

---

## 5. Ce qui a été amélioré dans le code (Session 11)

- `/api/health` (échec) expose désormais `uriConfigured` + un `hint` non secret,
  pour distinguer « non configuré » de « configuré mais injoignable », **sans
  jamais divulguer l'URI**.
- Tests de non-régression : `backend/tests/test_health_api.py`
  (chemin nominal en mode mock ; chemin d'échec diagnostique et sans fuite pour
  `uriConfigured` = `false` puis `true`).

---

## 6. Ce qui n'est PAS fait (honnêteté)

- **Aucune connexion Atlas n'a été établie** dans le sandbox (URI absent).
- L'application réelle des index (`--apply`) sur Atlas n'a **pas** été exécutée.
- Aucune donnée de production n'a été lue, écrite ou supprimée.
- Le mode `mock` reste la stratégie de test hors-ligne tant qu'Atlas n'est pas
  joignable depuis l'environnement d'exécution.

## Renvois

- `docs/EXTERNAL_SERVICES_CONFIGURATION.md` — variables/clés attendues (sans valeurs).
- `docs/INTEGRATIONS_STATUS.md` — état synthétique des intégrations.
- `backend/app/indexes.py`, `backend/scripts/ensure_indexes_cli.py` — index (additif).
