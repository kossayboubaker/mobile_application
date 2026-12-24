# Rapport Phase 1 — Sécurité P0/P1 et préparation technique FastAPI

**Date** : 2026-12-24
**Branche** : `phase/1-security` (créée depuis `phase/0-audit`)
**Statut** : lot terminé et testé — **en attente d'approbation propriétaire avant Phase 2**

---

## 1. Objectifs et périmètre

Conformément à l'« APPROBATION PHASE 1 — SPORT ENERGY » :

1. Corriger les vulnérabilités **P0/P1** côté Express (IDOR sessions/meals/water, authentification, CORS restrictif, rate limiting, JWT, logs de réinitialisation, fichiers ML/média privés, `node_modules` dans Git).
2. Sécuriser la persistance des jetons dans l'application **Flutter** (Keystore Android).
3. Désactiver les **comptes démo par défaut en production** et imposer **HTTPS en production**.
4. Préparer techniquement la **migration FastAPI + MongoDB Atlas** (socle modulaire, endpoint santé, test de parité avec Express, sans arrêter Express).
5. Ne démarrer **aucune fonctionnalité avancée** (Provider IA, GLB 3D, nouvelles sources USDA/OFF) avant validation sécurité.

Hors périmètre : réécriture complète FastAPI, refresh tokens, mise à jour majeure mongodb 6→7, acquisitions de datasets.

---

## 2. Sauvegarde et traçabilité Git

- **Sauvegarde préalable MongoDB** (script `server/src/backup.js`, `npm run backup`) :
  `backups/phase1-2026-12-24T10-59-40-370Z/` — 10 collections, 5 701 documents, ~5,2 Mo, `manifest.json` avec SHA-256 par collection. Dossier ignoré par Git.
- **Commits sur `phase/1-security`** (du plus ancien au plus récent) :

| Commit | Contenu |
|---|---|
| `ffae949` | `server/node_modules` retiré du suivi Git (1 337 fichiers) + `.gitignore` (`node_modules/`, `backups/`) |
| `da7c6a4` | Script de sauvegarde MongoDB avec manifeste SHA-256 |
| `58265c5` | Durcissement config/CORS/helmet/HTTPS/comptes désactivés/comptes démo dev-only |
| `a8e7fab` | Auth + propriété par utilisateur sessions/meals/water, rate limiting, ML admin-only, logs réinitialisation, suite `security_test.js` |
| `2f5b6f1` | Flutter : jeton JWT dans Keystore (`flutter_secure_storage`) + restauration de session au démarrage |
| `19ea409` | Socle FastAPI `backend/` + `/api/v1/health` + contrôle de parité Express |

---

## 3. Fichiers créés / modifiés

### Serveur Express (`server/`)

| Fichier | Nature | Changement |
|---|---|---|
| `src/config.js` | modifié | `JWT_SECRET` obligatoire (plus de valeur par défaut), `validateConfig()` avec règles de force (≥16 car., ≥32 en prod, valeurs faibles interdites), `ENABLE_DEMO_ACCOUNTS` désactivé par défaut si `NODE_ENV=production`, `CORS_ORIGINS` en liste blanche |
| `src/server.js` | modifié | `helmet`, CORS en liste blanche (requêtes sans `Origin` des clients mobiles acceptées), `requireHttps` en production (`trust proxy`), suppression du statique `/media/processed`, `validateConfig()` au démarrage |
| `src/auth.js` | modifié | `optionalAuth` rejette les jetons de comptes désactivés (`isActive === false`) |
| `src/routes.js` | modifié | `createRateLimiter` (429 + `Retry-After`) : login 10/min, register 30/h, reset 5/min, directory 120/min, IA 30/min ; `rejectForeignId` (403) sur sessions/meals/water en POST et GET ; séance forcée à l'utilisateur courant ; conflit 409 si `id` de séance appartient à un autre ; `/api/ml/report` réservé admin ; jeton de réinitialisation plus jamais journalisé |
| `src/seed.js` | modifié | comptes démo créés uniquement si `demoAccountsEnabled && demoPassword` |
| `src/smoke_test.js` | modifié | vérifie désormais `/api/ml/report` → 401 sans jeton, 200 avec jeton admin ; nettoyage via jeton admin |
| `src/security_test.js` | **créé** | 38 contrôles de sécurité en direct (401/403/409, propriété, CORS, en-têtes, compte désactivé, reset non journalisé, rate limit) avec nettoyage des données temporaires |
| `package.json`, `package-lock.json` | modifiés | dépendance `helmet@^8.3.1`, scripts `security:test` et `backup` |
| `.gitignore` (racine) | modifié | `node_modules/`, `backups/` |

### Flutter (`lib/`, `pubspec.*`)

| Fichier | Nature | Changement |
|---|---|---|
| `lib/services/token_storage.dart` | **créé** | Lecture/écriture/suppression du jeton via `FlutterSecureStorage` (Keystore Android / Keychain iOS), erreurs de plateforme absorbées (tests, Keystore indisponible) |
| `lib/services/mongo_api_service.dart` | modifié | `setToken` persiste le jeton chiffré, `initialize()` recharge le jeton stocké, `clearMemoryToken()` |
| `lib/services/auth_service.dart` | modifié | `restoreSession()` revalide le jeton via `/auth/me` (401/403 → purge ; réseau indisponible → jeton conservé pour prochain démarrage) ; `refreshCurrentUser` purge la session sur 401/403 ; `logout` supprime le jeton stocké |
| `lib/main.dart` | modifié | `await AuthService().restoreSession()` après l'initialisation API |
| `pubspec.yaml`, `pubspec.lock` | modifiés | `flutter_secure_storage: ^11.2.0` (minSdk 24, déjà le défaut Flutter du projet) |
| `linux/…`, `macos/…`, `windows/…` (registrants) | générés | enregistrement automatique du plugin par `flutter pub get` |

### Backend FastAPI (`backend/`, nouveau)

| Fichier | Rôle |
|---|---|
| `app/config.py` | Lit les identifiants depuis `server/.env` (aucun secret versionné) : `MONGODB_URI`, `MONGODB_DB`, `FASTAPI_PORT` (8000), `CORS_ORIGINS` |
| `app/db.py` | Client Mongo `pymongo` mis en cache, fermeture propre |
| `app/routers/health.py` | `GET /api/v1/health` : `ping` + compteurs `collections` au format Express ; 503 sans détail sensible si base indisponible |
| `app/main.py` | Application FastAPI (`/api/v1/docs`), CORS restrictif aligné `CORS_ORIGINS` |
| `scripts/parity_check.py` | Compare Express `/api/health` et FastAPI `/api/v1/health` |
| `tests/test_health_parity.py` | 6 tests pytest (ignorés si un service n'est pas lancé) |
| `requirements.txt`, `requirements-dev.txt`, `README.md` | Dépendances épinglées et principes de migration |

---

## 4. Décisions techniques

- **Express reste l'API de référence** (port 3000) ; FastAPI démarre en parallèle sur le port 8000 avec le préfixe `/api/v1` et les mêmes identifiants lus dans `server/.env`. Aucune double écriture.
- **Jeton JWT côté Flutter** : stocké chiffré dans le Keystore ; seule sa revalidation `/auth/me` au démarrage décide de la session. Un échec réseau ne détruit pas le jeton stocké ; un 401/403 le purge.
- **Sessions** : l'`id` de séance est validé (requis) et un identifiant déjà détenu par un autre athlète renvoie 409 plutôt que d'être écrasé.
- **Rate limiting** en mémoire par processus (suffisant pour un serveur unique de dev/préprod) ; une solution distribuée (Redis/Atlas) est à prévoir si scale horizontal.
- **Pas de jeton de réinitialisation journalisé ni renvoyé** (aucun fournisseur e-mail configuré).

---

## 5. Données et sources

- Aucune nouvelle source de données intégrée (hors périmètre Phase 1).
- Données MongoDB intactes après les modifications et les tests : `exercises=958`, `foods=3554`, `videos=120`, `feature_content=1039`, `users=10`, `publications=0`.
- Remarque de traçabilité : une exécution accidentelle de `seed.js` (idempotent) pendant un contrôle de syntaxe a été constatée ; vérification via `/api/health` = compteurs inchangés. Aucune perte.

---

## 6. Tests exécutés et résultats bruts

| Test | Commande | Résultat |
|---|---|---|
| Sauvegarde | `cd server && npm run backup` | 10 collections exportées, manifeste SHA-256, `backups/phase1-2026-12-24T10-59-40-370Z` |
| Sécurité API (38 contrôles) | `cd server && npm run security:test` | `Security tests: 38 passed, 0 failed` |
| Fumée API (33 contrôles) | `cd server && npm run smoke` (serveur redémarré) | `Smoke tests: 33/33 passed` |
| Analyse statique Flutter | `flutter analyze` | `No issues found!` |
| Tests Flutter (136) | `flutter test --dart-define=MONGO_API_URL=http://127.0.0.1:3999` | `00:22 +136: All tests passed!` |
| Build APK debug | `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:3000` | `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| Parité Express ↔ FastAPI | `python backend/scripts/parity_check.py` | `PARITY OK - collections {"exercises": 958, "foods": 3554, "videos": 120, "publications": 0, "users": 10, "featureContent": 1039}` |
| Tests FastAPI | `python -m pytest backend/tests -q` | `6 passed in 1.30s` |
| Scanner de secrets | `python scripts/check_secrets.py` | `Secret scan passed.` (exit 0) |
| Config production sans secret | `JWT_SECRET= node -e "…validateConfig()"` | `THROWS: Configuration invalide : JWT_SECRET est requis.` |
| Config production secret court | `NODE_ENV=production JWT_SECRET=short …` | `THROWS: … JWT_SECRET est trop faible … au moins 32 caractères en production.` |
| Comptes démo en production | `NODE_ENV=production … config.demoAccountsEnabled` | `false` |

### Vérifications sur téléphone physique (Infinix HOT 20, Android, `09725372AV003261`)

Captures dans `C:/Users/kossa/AppData/Local/Temp/sport_energy_check/` :

| Scénario | Capture | Résultat observé |
|---|---|---|
| Données app effacées → lancement | `login_after_clear.png` | Écran de connexion |
| Connexion athlète `test.phone@sportenergy.tn` | `logged_in.png` | Tableau de bord « Bonjour, Phone », campagnes et contenus chargés depuis l'API |
| **Fermeture forcée puis relance** | `after_relaunch.png` | **Session restaurée automatiquement** (tableau de bord, sans reconnexion) |
| Déconnexion (confirmation) puis relance | `logout_tap.png`, `relaunch_after_logout.png` | Retour à l'écran de connexion : **jeton supprimé** |
| Athlète → onglet Workouts → Bibliothèque | `athlete_workouts.png`, `exercise_library.png` | Bibliothèque d'exercices chargée depuis l'API (958 exercices) |
| Connexion Coach `coach@sportenergy.tn` | `coach_home2.png` | Accueil « ESPACE COACH PRO » (routage par rôle opérationnel) |

---

## 7. Fonctionnalités : terminé / partiel / bloqué

- **Terminé** : IDOR sessions/meals/water corrigé (POST+GET) ; authentification obligatoire ; CORS liste blanche ; en-têtes helmet ; rate limiting auth/IA/directory ; `JWT_SECRET` sans repli + validation ; jeton de reset non journalisé ; `/media/processed` non servi et `/api/ml/report` admin-only ; `/media/videos` toujours servi ; comptes désactivés rejetés ; comptes démo prod off par défaut ; HTTPS middleware prod ; `node_modules` hors Git ; persistance Keystore + restauration/purge de session Flutter ; sauvegarde MongoDB + script ; suite sécurité 38 contrôles ; socle FastAPI + parité santé.
- **Partiel / différé (Phase 2 ou décision propriétaire)** : refresh tokens et rotation (Express garde 7 j) ; HTTPS réel derrière reverse proxy (middleware prêt, déploiement non fait) ; rate limiting distribué ; montée mongodb 6.12 → 7.x (breaking) ; vérification UI du rôle Admin sur téléphone (couverte par API uniquement, identifiants admin non manipulés dans l'UI).
- **Bloqué** : aucun.

---

## 8. Risques, limites et points d'attention

- `npm audit` signale 1 vulnérabilité **critical** dans `mongodb@6.12` ; la correction impose `mongodb@7.x` (changement majeur). Non appliqué en Phase 1 pour éviter une régression ; à planifier en Phase 2 avec run complet des suites smoke + sécurité.
- Le rate limiting en mémoire est réinitialisé au redémarrage du serveur.
- `flutter_secure_storage` 11.2.0 impose Android minSdk 24 (le projet est déjà sur 24 ; téléphone test Android récent).
- Les tests Flutter d'échec réseau ont été exécutés avec `MONGO_API_URL` pointant sur un port fermé afin de ne pas écrire sur MongoDB Atlas.
- Les comptes démo restent actifs par défaut hors production (`ENABLE_DEMO_ACCOUNTS=true`) ; en production ils sont désactivés et un mot de passe démo personnalisé est exigé s'ils sont réactivés.

---

## 9. Plan de rollback

1. **Code** : `git revert <commit>` ciblé sur `phase/1-security` (commits atomiques listés §2) ; `phase/0-audit` reste intact.
2. **Base de données** : aucune migration de schéma ; les tests créent/nettoyent leurs comptes temporaires. En cas de besoin, restauration depuis `backups/phase1-2026-12-24T10-59-40-370Z/` (EJSON relaxed:false).
3. **Flutter** : retirer le plugin `flutter_secure_storage` et revenir à `2f5b6f1^` ; l'app fonctionne alors avec un jeton en mémoire (comportement Phase 0).
4. **FastAPI** : simple arrêt du processus port 8000 ; aucun impact sur Express.

---

## 10. Approbations requises

- Validation du lot sécurité P0/P1 et de la persistance sécurisée des jetons.
- Validation du socle FastAPI et du principe de migration progressive parité d'abord (port 8000, `/api/v1`).
- Autorisation pour la **Phase 2** : migration progressive des endpoints Express → FastAPI (lecture catalogue d'abord, puis auth, puis écritures santé/social), refresh tokens, mise à jour mongodb 7.x.

**Aucun travail de Phase 2 ni de fonctionnalité avancée n'a été démarré.**
