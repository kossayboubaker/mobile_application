# Tests sur téléphone Android (ADB) — Sport Energy

> Procédure locale pour installer et tester l'app Flutter sur un **appareil
> physique** via ADB. Aucun secret requis. Les étapes marquées ⚠️ dépendent de
> l'environnement (ADB côté poste local).

---

## 0. Règle obligatoire (opposable)

La règle du propriétaire fait foi :
[docs/REGLE_DEV_TEST_TELEPHONE_PHYSIQUE.md](REGLE_DEV_TEST_TELEPHONE_PHYSIQUE.md).

Boucle imposée (§5) :

DÉVELOPPEMENT → TESTS AUTOMATISÉS → INSTALLATION SUR TÉLÉPHONE → TEST PHYSIQUE → CORRECTIONS → VALIDATION → COMMIT → PUSH.

Rapport obligatoire après chaque tâche (§6) : nom de la tâche, modifications,
fichiers modifiés, résultats backend / `flutter analyze` / `flutter test`,
détection ADB + modèle d'appareil, version APK installée, tests réellement
réalisés sur le téléphone, bugs corrigés, résultat (`validé`/`bloqué`), hash du
commit, confirmation du push sur `origin/version_cloud`.

Accès physique (§4) : si l'environnement de travail (ex. TRAE Cloud) n'a **pas**
d'ADB/USB, **ne pas prétendre** que les tests physiques ont été exécutés —
identifier la limitation et demander uniquement les interventions nécessaires
sur le PC, puis reprendre les tests dès que l'accès est disponible.

## 1. Pré-requis (poste local, pas le sandbox cloud)

- Flutter SDK (`flutter --version`) et plateforme Android (SDK/platform-tools).
- `adb` disponible dans le `PATH` (`adb version`).
- Un téléphone Android avec **Débogage USB activé**.
- Un backend Sport Energy démarré (voir §3).

> Remarque environnement : dans le sandbox cloud, `adb` **n'est pas** installé ;
> ces étapes sont donc à exécuter sur un **poste local** disposant du SDK Android.

## 2. Détection de l'appareil

```bash
adb devices -l          # l'appareil doit apparaître en « device »
adb shell getprop ro.product.model
```

## 3. Backend à cibler (branche `version_cloud`)

Topologie réelle :

- **FastAPI `:8000` = gateway** — porte les modules migrés (`/api/athlete/*`,
  `/api/ai/*`, média…) et **proxifie** vers Express les routes non encore
  migrées via `EXPRESS_FALLBACK_URL`.
- **Express `:3000` = API de référence** — reste joignable directement et sert
  de repli au proxy.

Le mobile doit donc pointer sur **FastAPI `:8000`**.

```bash
# Terminal 1 — API de référence (repli)
cd server && npm start          # écoute sur :3000

# Terminal 2 — gateway FastAPI (proxy vers :3000)
EXPRESS_FALLBACK_URL=http://127.0.0.1:3000 \
  python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --app-dir backend
```

Vérification :

```bash
curl -s http://localhost:8000/api/health
```

## 4. Construction et installation

```bash
flutter devices         # l'appareil doit être listé

# Lancer en debug (build debug autorise le HTTP en clair, cf. debug/AndroidManifest.xml)
flutter run -d <deviceId> --dart-define=MONGO_API_URL=http://<ip-lan>:8000

# ou APK debug
flutter build apk --debug --dart-define=MONGO_API_URL=http://<ip-lan>:8000
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## 5. Pointer le mobile vers le backend

- **USB + `adb reverse` (recommandé, évite les problèmes de Wi-Fi/pare-feu)** :

```bash
adb reverse tcp:8000 tcp:8000
flutter run -d <deviceId> --dart-define=MONGO_API_URL=http://localhost:8000
```

- **Sans `adb reverse`** : utiliser l'IP LAN du poste
  (`--dart-define=MONGO_API_URL=http://<ip-lan>:8000`) et autoriser le port
  `8000` dans le pare-feu Windows.

> HTTP en clair : autorisé uniquement en **debug** (`android/app/src/debug/`
> `AndroidManifest.xml` → `usesCleartextTraffic="true"`). En **profil/release**,
> HTTP en clair est bloqué par Android → utiliser `adb reverse` en debug, ou
> servir l'API en HTTPS.

## 6. Scripts locaux (poste Windows)

Pour éviter de retenir les commandes, deux scripts à la racine du dépôt :

```powershell
# Détecte le téléphone connecté et lance l'app sur FastAPI :8000 (IP Wi-Fi du PC)
.\run_phone.ps1

# Variantes
.\run_phone.ps1 -AdbReverse        # USB + adb reverse tcp:8000 (cible localhost)
.\run_phone.ps1 -Port 3000         # cibler Express (API de référence)

# Lancer sur un device explicite (sans détection), ou forcer l'URL
.\run_app.ps1 -d <deviceId>
.\run_app.ps1 -d <deviceId> -ApiUrl http://192.168.1.116:8000
```

Priorité de l'URL : `-ApiUrl` > `-AdbReverse` > variable `MONGO_API_URL` du
fichier `.env` racine > détection automatique.

## 7. Vérifications manuelles prioritaires

1. Démarrage / connexion (session restaurée ou non).
2. **Programme d'entraînement** : aperçu (aucune écriture), activation
   (nouvelle version), historique (anciennes versions conservées), adaptation
   (`autoApplied = false` affiché).
3. Comportement hors-ligne (mode avion) : états vides/erreurs honnêtes.
4. Parcours critiques existants (profil, mesures, dashboard 360°).

## 8. Journalisation

```bash
adb logcat | grep flutter
adb shell run-as <package> ls files   # inspection locale si nécessaire
```

## 9. Limites / sécurité

- Aucune donnée de production ne doit être modifiée pendant ces tests.
- Utiliser un **compte de test** dédié.
- Ne pas committer d'identifiants ni de tokens issus de l'appareil.
