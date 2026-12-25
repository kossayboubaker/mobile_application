# Tests sur téléphone Android (ADB) — Sport Energy

> Procédure locale pour installer et tester l'app Flutter sur un **appareil
> physique** via ADB. Aucun secret requis. Les étapes marquées ⚠️ dépendent de
> l'environnement (ADB côté poste local).

---

## 1. Pré-requis (poste local, pas le sandbox cloud)

- Flutter SDK (`flutter --version`) et plateforme Android (SDK/plateform-tools).
- `adb` disponible dans le `PATH` (`adb version`).
- Un téléphone Android avec **Débogage USB activé**.
- Le backend FastAPI accessible (voir §4).

> Remarque environnement : dans le sandbox cloud, `adb` **n'est pas** installé ;
> ces étapes sont donc à exécuter sur un **poste local** disposant du SDK Android.

## 2. Détection de l'appareil

```bash
adb devices -l          # l'appareil doit apparaître en « device »
adb shell getprop ro.product.model
```

## 3. Construction et installation

```bash
flutter devices         # l'appareil doit être listé
flutter run -d <deviceId>
# ou
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

## 4. Pointer le mobile vers le backend

- USB + `adb reverse` (recommandé, évite les problèmes de Wi-Fi) :

```bash
adb reverse tcp:3000 tcp:3000   # API FastAPI/Express locale
flutter run -d <deviceId> --dart-define=MONGO_API_URL=http://localhost:3000
```

- Sans `adb reverse` : utiliser l'IP LAN du poste
  (`--dart-define=MONGO_API_URL=http://<ip-lan>:3000`).

## 5. Vérifications manuelles prioritaires

1. Démarrage / connexion (session restaurée ou non).
2. **Programme d'entraînement** : aperçu (aucune écriture), activation
   (nouvelle version), historique (anciennes versions conservées), adaptation
   (`autoApplied = false` affiché).
3. Comportement hors-ligne (mode avion) : états vides/erreurs honnêtes.
4. Parcours critiques existants (profil, mesures, dashboard 360°).

## 6. Journalisation

```bash
adb logcat | grep flutter
adb shell run-as <package> ls files   # inspection locale si nécessaire
```

## 7. Limites / sécurité

- Aucune donnée de production ne doit être modifiée pendant ces tests.
- Utiliser un **compte de test** dédié.
- Ne pas committer d'identifiants ni de tokens issus de l'appareil.
