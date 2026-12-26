# Sport Energy

Application Flutter de coaching sportif. SDK ^3.9.2.

## Rôles
- **Athlète** : dashboard, séances, IMC, nutrition, IA
- **Coach** : programmes, équipe, assignation
- **Nutritionniste** : repas, suivi athlètes
- **Administrateur** : gestion utilisateurs, rôles, audit

## Lancement rapide

```bash
flutter pub get
flutter run -d chrome
```

La base SQLite Web utilise `web/sqflite_sw.js` et `web/sqlite3.wasm`, versionnés
dans le dépôt, et persiste dans IndexedDB. Le binaire WASM doit correspondre à
la version `sqlite3` résolue dans `pubspec.lock` (actuellement 3.9.2). Le package
`sqflite_common_ffi_web` télécharge encore SQLite 2.4.6 avec sa commande `setup`,
ce qui est incompatible avec cette version : utilisez le binaire correspondant
à la version verrouillée avant de régénérer les assets. Le binaire 3.9.2 actuel
provient de `https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.9.2/sqlite3.wasm`.

```bash
dart run sqflite_common_ffi_web:setup --force
```

## Backend MongoDB

L'application utilise une seule base **MongoDB Atlas**, exposée par **deux
backends** qui partagent la configuration `server/.env` (ignoré par Git) :

- **FastAPI** (`backend/app`, passerelle principale, `:8000`) — cible de
  migration, contrats identiques à Express sous `/api`.
- **Express** (`server/src`, API de secours, `:3000`) — routes non encore
  migrées.

Copiez le modèle **`server/env.example`** vers `server/.env` et renseignez
`MONGODB_URI`, `MONGODB_DB`, `JWT_SECRET`, `ADMIN_EMAIL`, `ADMIN_PASSWORD` et
éventuellement `OPENROUTER_API_KEY`, `EXPRESS_FALLBACK_URL` et les variables
média. Détails : `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.

```bash
# Express (API de référence / secours)
cd server
npm install
npm run seed     # exercices, aliments CIQUAL, vidéos, contenus, admin
npm start        # API sur http://localhost:3000
npm run smoke    # tests de fumée API
```

```bash
# FastAPI (passerelle principale)
python -m venv .venv && . .venv/bin/activate
pip install -r backend/requirements.txt
uvicorn backend.app.main:app --host 0.0.0.0 --port 8000
# docs OpenAPI : http://localhost:8000/api/v1/docs
```

Sans `MONGODB_URI`, `/api/health` renvoie `503` (`dbConnected=false`) : voir
`docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md`. Les tests backend s'exécutent hors-ligne
avec `SPORT_ENERGY_TEST_MODE=mock`.

Architecture et endpoints : `ARCHITECTURE.md`, `API_DOCUMENTATION.md`,
`DATABASE_DOCUMENTATION.md`, mise en service : `DEPLOYMENT_GUIDE.md`.

Côté Flutter, l'URL de l'API est configurable :

```bash
flutter run --dart-define=MONGO_API_URL=http://192.168.1.20:3000
```

Par défaut : `http://10.0.2.2:3000` sur émulateur Android, `http://localhost:3000`
ailleurs. Le manifeste Android de debug autorise le HTTP local ; en production,
servez l'API derrière HTTPS. Ne passez jamais de clés fournisseur IA à Flutter.

### Téléphone Android réel

`10.0.2.2` ne fonctionne que sur l'émulateur : sur un téléphone physique, le
téléphone doit joindre l'IP Wi-Fi du PC. Le serveur écoute déjà sur toutes les
interfaces (`0.0.0.0:3000`).

1. Même Wi-Fi pour le PC et le téléphone ; autoriser Node.js/port 3000 dans le
   pare-feu Windows (profil réseau courant).
2. Brancher le téléphone en USB avec le débogage USB, puis :

```powershell
.un_phone.ps1
```

ou manuellement (IP à adapter, ici `192.168.1.116`) :

```bash
flutter run -d <device-id> --dart-define=MONGO_API_URL=http://192.168.1.116:3000
```

Si l'API n'est pas joignable, l'écran de connexion affiche désormais un message
explicite avec l'URL tentée au lieu de rester sur le chargement.

## Tests

```bash
flutter test
flutter analyze
```

## Architecture
- `lib/pages/` — UI par rôle
- `lib/services/` — accès base de données et API
- `lib/providers/` — état global (Provider)
- `lib/models/` — modèles de données
- `lib/data/` — données embarquées encore utilisées par certaines fonctions
- `test/` — tests unitaires

## Pipeline données, CV et ML

- Vidéos wger (CC-BY-SA 4) : `python scripts/data_pipeline/prepare_video_dataset.py`
- Pose MediaPipe + features : `python scripts/data_pipeline/extract_pose_dataset.py`
- Entraînement classifieur : `python scripts/data_pipeline/train_video_ml.py`
- Inférence sur une vidéo : `python scripts/data_pipeline/predict_video.py <video.mp4>`
- Rapports : `data/reports/`, `data/processed/ml_report.json`, `docs/reports/`.

## Déploiement
Voir `docs/reports/` pour les rapports de phases et
`docs/reports/PHASE5_MONGODB_CV_ML_REPORT.md` pour le backend MongoDB et le
pipeline CV/ML. Les commandes de développement ne constituent pas une
configuration de production; ne déployez pas de secrets côté client.
