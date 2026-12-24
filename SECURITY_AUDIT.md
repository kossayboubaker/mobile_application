# SECURITY_AUDIT — Sport Energy (Phase 0)

**Date :** 2026-12-24 — **Mode :** lecture seule — **Périmètre :** `lib/`, `server/`, `android/`, `ios/`, configurations, Git.
**Règle :** aucune valeur de secret n'est reproduite dans ce document.

---

## 1. Synthèse

| Sévérité | Nombre | Sujets principaux |
|---|---:|---|
| **P0** | 2 | IDOR endpoints santé ; `node_modules` versionné |
| **P1** | 9 | CORS `*`, rate-limit auth absent, secret JWT de repli, reset token en log, `/media/processed` public, token non persisté sécurisé, comptes démo, HTTP prod, absence SMTP |
| **P2** | 4 | `.env` racine obsolète, pas de `NSCameraUsageDescription`, secrets scanner bruité par node_modules, consentements non structurés |
| **P3** | 3 | label app `projetmobile`, doublons legacy, i18n |

---

## 2. Ce qui est déjà en place (points positifs)

- **Secrets côté serveur uniquement** : `server/.env` ignoré par Git (`.gitignore` → `.env`, `.env.*`). `flutter analyze`/`lib/` : aucune clé API, aucun URI Mongo, aucun mot de passe admin en dur (recherche `openrouter|groq|api key|secret` : seuls des textes d'information UI/comptes rendus).
- **Scan de secrets automatisé** : `scripts/check_secrets.py` + `.github/workflows/secret-scan.yml` (push/PR) ; exécuté le 2026-12-24 → exit 0, seules occurrences dans `server/node_modules` (documentation/crypto callbacks, valeurs expurgées).
- **Authentification serveur** : bcryptjs (cost 10) pour les mots de passe ; JWT signé HS256 via `JWT_SECRET` ; `optionalAuth` recharge l'utilisateur depuis la base (`users`) à chaque requête → un utilisateur désactivé ou changé de rôle est immédiatement reflété si le doc change ; `requireAuth`/`requireRole` protègent les routes admin (`/users`, rôles `Administrator/Admin/Superuser`, avec normalisation casse).
- **Admin** : identifiants seedés depuis `ADMIN_EMAIL`/`ADMIN_PASSWORD` (plus de mot de passe admin injecté dans Flutter, cf. `SECURITY_FOUNDATION_REPORT.md`).
- **Mots de passe locaux** : BCrypt salé + migration des anciens SHA-256 au login (v12+).
- **Garde-fou IA** : mots-clés sensibles (douleur, blessure, grossesse, malaise…) → réponse prudente non médicale (`ai.js`, `model: 'safety-guardrail'`).
- **Permissions caméra** : Android `CAMERA` + `uses-feature required=false` ; `usesCleartextTraffic` uniquement dans le manifeste **debug**. Consentement explicite affiché avant caméra/photo dans l'UI (`consentRef` enregistré pour `pose_sessions`/`meal_analyses`).
- **Publications** : suppression réservée à l'auteur ou à un admin ; commentaires/likes authentifiés ; le blog/directory n'expose pas les e-mails (`directoryUser` sans `email`).
- **Mot de passe oublié** : réponse générique (pas d'énumération d'e-mails), jeton aléatoire 24 octets stocké hashé SHA-256, expiration 30 min, usage unique.

---

## 3. Constats détaillés

### 3.1 P0 — Contrôle d'accès absent sur les données santé (IDOR / BOLA)

**Fichiers :** `server/src/routes.js` lignes ~701–811 (`POST/GET /api/sessions`, `POST/GET /api/meals`, `POST/GET /api/water`).

**Constat :**
- Ces routes utilisent uniquement `optionalAuth` (aucune obligation d'authentification) et acceptent `athleteId` / `userId` fourni par le client (`req.body` ou `req.query`) **sans vérifier qu'il correspond à `req.user.idUtilisateur`**, ni le rôle, ni un lien coach/athlète.
- Conséquences : lecture (GET) et écriture/suppression logique (upsert) de séances, repas (`meal_logs` avec `nutritionRange`, `consents`), et suivi d'eau de **n'importe quel utilisateur** si son `idUtilisateur` est connu. Les identifiants sont exposés par `/api/users/directory` (UUID `idUtilisateur` visible pour tout utilisateur authentifié).
- `POST /api/sessions` fait un `updateOne({id}, {upsert:true})` : un tiers peut écraser une séance existante en devinant/observant l'id.

**Recommandation (Phase 1/2) :** `requireAuth` obligatoire ; `userId`/`athleteId` = `req.user.idUtilisateur` par défaut, forcé côté serveur ; autoriser un coach/nutritionniste/médecin uniquement via relation vérifiée + consentement ; refuser les accès croisés ; tests d'autorisation par rôle/propriétaire.

### 3.2 P0 — `server/node_modules/` versionné dans Git

**Constat :** `git ls-files server/node_modules` → **1 337 fichiers suivis** (sur 1 803 fichiers suivis au total). `.gitignore` ne contient pas `node_modules/`.
**Risques :** gonflement du dépôt, dépendances obsolètes/vulnérables figées sans audit (`npm audit` non suivi), impossibilité de fournir de vraies preuves `npm ci`, faux positifs du scan de secrets, bruit dans les diffs.
**Recommandation :** ajouter `node_modules/` au `.gitignore`, `git rm -r --cached server/node_modules`, commit dédié, puis `npm ci` reproductible. Vérifier `git ls-files` après coup.

### 3.3 P1 — CORS ouvert à toutes les origines
`server/src/server.js` : `app.use(cors())` → `Access-Control-Allow-Origin: *`. Pour une API mobile ce n'est pas bloquant, mais toute origine web peut appeler l'API (avec le jeton d'un utilisateur si exposé). **Recommandation :** liste blanche d'origines (ou désactiver CORS si uniquement mobile) + `helmet` + désactivation `x-powered-by` (déjà faite).

### 3.4 P1 — Rate limiting insuffisant
Seuls `/api/ai/*` et `/api/nutrition/*` ont un `rateLimit` (30 req/min/IP, Map en mémoire → non partagée en multi-instance et croissante sans purge). **Aucune limite** sur `/api/auth/login`, `/register`, `/forgot-password`, `/reset-password`, ni `/api/users/directory`. **Risque :** brute-force de mots de passe, spam de resets, énumération/scraping du directory. **Recommandation :** limiteur dédié auth (ex. 5–10 tentatives/min/IP + backoff) et limiteur global.

### 3.5 P1 — Secret JWT de repli et durée de vie
`server/src/config.js` : `jwtSecret: required('JWT_SECRET', 'sport-energy-dev-secret-change-me')` → si `JWT_SECRET` est absent, le serveur démarre avec un secret connu. `JWT_EXPIRES_IN` par défaut `7d`, pas de refresh token/rotation, pas de révocation (logout purement client). **Recommandation :** échec au démarrage si `JWT_SECRET` absent/faible en production ; access token court + refresh rotation ; invalidation côté serveur si rôle/suppression change.

### 3.6 P1 — Jeton de réinitialisation imprimé dans les logs
`routes.js` `/auth/forgot-password` : `if (process.env.NODE_ENV !== 'production') console.log('[dev] Password reset token ...')`. Le serveur lancé via `npm start` n'a pas `NODE_ENV=production` → le jeton apparaît dans la sortie standard (fichiers de log, consoles partagées). De plus **aucun e-mail n'est envoyé** : le flux est inutilisable en production. **Recommandation :** ne jamais logger le jeton ; intégrer SMTP (ou service e-mail) via variables d'environnement serveur ; ou désactiver le flux tant que l'e-mail n'est pas branché.

### 3.7 P1 — `/media/processed` expose publiquement des artefacts internes
`server.js` : `app.use('/media/processed', express.static(...data/processed))`. Sont téléchargeables sans auth : `models/exercise_classifier.joblib`, `ml_report.json`, `cv_pose_features.json`, `exercise_catalog.json`, `nutrition_catalog.json`, `anatomy_muscles.json`. **Recommandation :** ne servir en statique que les médias destinés au client (ou déplacer modèles/rapports hors de la racine statique), exiger auth pour le reste.

### 3.8 P1 — Jeton d'authentification Flutter uniquement en mémoire
`lib/services/mongo_api_service.dart` : `static String? _token;` ; aucun `flutter_secure_storage` dans `pubspec.yaml`. La session est perdue à chaque redémarrage ; l'option « Se souvenir » n'a pas de stockage sécurisé. Aucune donnée sensible persistée côté client n'est chiffrée (SQLite local contient utilisateurs/mesures/rapports de douleur en clair). **Recommandation :** `flutter_secure_storage` pour les jetons ; évaluer le chiffrement SQLite (SQLCipher) ou au minimum la minimisation.

### 3.9 P1 — Comptes de démonstration avec mot de passe par défaut
`server/src/seed.js` crée 10 utilisateurs (admin, coach, nutritionniste, docteur, athlètes…) dont le mot de passe démo est connu (`DEMO_ACCOUNT_PASSWORD` par défaut dans `config.js`). En production, ces comptes = accès non autorisés. **Recommandation :** ne pas exécuter le seed démo sur la base de production, ou forcer un mot de passe aléatoire, désactiver par défaut, et séparer `seed-demo` de `seed-catalog`.

### 3.10 P1 — Transport en clair
L'app utilise HTTP local (`http://192.168.1.116:3000`), autorisé en debug uniquement ; `INTERNET` est déclaré dans le manifeste principal ; aucune configuration HTTPS/TLS côté API. Pour la production : HTTPS obligatoire (reverse proxy), `usesCleartextTraffic` absent en release (déjà le cas), validation de certificats.

### 3.11 P1 — Absence de journalisation d'audit serveur et de consentements structurés
Les accès professionnels aux données de santé ne sont pas journalisés côté serveur (le journal d'audit admin est local SQLite) ; `consentRef` est un simple texte libre sans table `consents` versionnée. **Recommandation (spec §14) :** collection `consents` (type, version, date, retrait), `audit_logs` serveur (acteur, action, ressource, date), sans données de santé dans les logs.

### 3.12 P2 — Autres constats
- **`.env` racine obsolète** : contient des clés `SUPABASE_*` et une clé `OPENROUTER_API_KEY` (gitignoré, non suivi, non chargé par `server/`). Risque de confusion/divulgation locale. À supprimer ou vider après validation (hors Phase 0).
- **`.env.example` racine** encore orienté Supabase.
- **iOS** : `ios/Runner/Info.plist` n'a pas `NSCameraUsageDescription` → crash si caméra utilisée sur iOS. Ajouter si iOS ciblé.
- **`.vscode/settings.json`** contient `"deno.enablePaths": ["supabase/functions"]` (résidu).
- **Dépendances** : pas d'`npm audit` ni de vérification de vulnérabilités récente (node_modules versionné). À exécuter après le nettoyage Git.
- **`server.js`** journalise les erreurs internes (`err.message`) en console : vérifier qu'aucun secret n'y transite.
- **`/api/ml/report`** et `/api/health` publics : `/health` expose le nombre d'utilisateurs et la config IA (nom du modèle) ; acceptable en dev, à restreindre en prod.
- **Taille de payload** : `express.json({limit:'8mb'})` — nécessaire pour les images repas ; vérifier validation de taille/type côté serveur (le flux photo n'accepte que data URL ? à vérifier dans `ai.js`).

### 3.13 P3 — Hygiène
- Label Android `projetmobile` (au lieu de « Sport Energy »).
- Doublons legacy : `lib/pages/exercise_detail_page.dart` vs `workout/exercice_detail_page.dart` ; `GroqService` wrapper.
- Aucun `flutter_secure_storage`, pas de certificate pinning, pas de ProGuard/obfuscation en release (signature release = clés debug dans `build.gradle.kts`, TODO présent).

---

## 4. Vérifications réalisées (preuves)

| Vérification | Commande / méthode | Résultat |
|---|---|---|
| Secrets dans les fichiers suivis | `python scripts/check_secrets.py` | exit 0 ; seules occurrences dans `server/node_modules` (expurgées) |
| `.env` suivis par Git | `git ls-files \| grep -iE "\.env\|secret\|key"` | seul `.env.example`, `scripts/check_secrets.py`, `scripts/test_check_secrets.py` (+ node_modules) : `server/.env` et `.env` racine **non suivis** |
| Références Supabase dans le code | `grep -rniE supabase lib server/src` | aucune dans `lib/` ni `server/src/` ; résidus dans `.agents/` et `.vscode/settings.json` |
| Clés IA côté client | `grep -rniE "openrouter\|groq\|api[_-]?key\|secret" lib` | uniquement textes UI et nom de classe `GroqService` (proxy) |
| Permissions Android | `AndroidManifest.xml` | `INTERNET`, `CAMERA`, `uses-feature camera required=false` ; cleartext uniquement en debug |
| Protection des routes admin | `routes.js` (`requireRole`) | OK pour `/users/*` ; **absent** pour sessions/meals/water |
| CI secrets | `.github/workflows/secret-scan.yml` | présent, exécute scanner + tests |

**Non vérifié en Phase 0 :** audit des vulnérabilités des dépendances (`npm audit`, `flutter pub outdated`), analyse de l'historique Git complet (recherche de secrets historiques), tests d'exploitation (pentest) — à planifier en Phase 1/13.

---

## 5. Plan de remédiation proposé (hors Phase 0, à valider)

| Ordre | Action | Sévérité | Phase proposée |
|---|---|---|---|
| 1 | Auth + ownership sur `/api/sessions`, `/api/meals`, `/api/water` + tests d'autorisation | P0 | Phase 1 (correctif sécurité) |
| 2 | Retirer `server/node_modules` du suivi Git + `.gitignore` | P0 | Phase 1 |
| 3 | CORS liste blanche, helmet, rate-limit auth/global | P1 | Phase 1 |
| 4 | JWT secret sans repli, tokens courts + refresh | P1 | Phase 2 |
| 5 | Supprimer le log du reset token ; SMTP | P1 | Phase 9 |
| 6 | Restreindre `/media/processed` | P1 | Phase 1 |
| 7 | `flutter_secure_storage` (et éventuellement chiffrement local) | P1 | Phase 2 |
| 8 | Séparer seed démo / seed catalogue ; comptes démo désactivables | P1 | Phase 1 |
| 9 | HTTPS en production, release signing | P1 | Phase 13 |
| 10 | Consentements structurés + audit serveur | P1 | Phase 2/3 |
| 11 | Nettoyage `.env` racine, `.env.example`, `.vscode`, Info.plist, label | P2/P3 | Phase 1 |
