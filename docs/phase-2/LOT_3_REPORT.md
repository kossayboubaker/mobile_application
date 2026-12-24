# Rapport LOT 3 — Système de Refresh Tokens (Phase 2)

**Branche** : `phase/2-fastapi-migration`
**Statut** : terminé, tous les tests serveur, Flutter et téléphone réel au vert

## 1. Architecture retenue

| Élément | Choix |
|---|---|
| Access token | JWT HS256 existant (`sub`, `email`, `role`), durée courte `JWT_EXPIRES_IN` (défaut `15m`) |
| Refresh token | 48 octets aléatoires (`crypto.randomBytes`), encodé base64url (64 caractères), **opaque** (non JWT) |
| Stockage serveur | Collection `refresh_sessions`, seule l'empreinte **SHA-256** du jeton est stockée ; le jeton brut n'est jamais enregistré ni journalisé |
| Rotation | Chaque `POST /auth/refresh` consomme l'ancien jeton (`rotatedAt`, `replacedByHash`) et émet une nouvelle paire dans la même famille (`familyId`) |
| Détection de réutilisation | Si un jeton déjà tourné est présenté : toute la famille est révoquée (`revokedReason: 'reuse_detected'`) et la requête renvoie 401 |
| Révocation | Par session (`logout`), toutes sessions (`logout-all`), changement de mot de passe (`password_change`), réinitialisation (`password_reset`), compte désactivé (`account_disabled`) ou supprimé (`account_deleted`) |
| Durée de vie | `REFRESH_TOKEN_TTL_DAYS` (défaut `30`), index TTL MongoDB sur `expiresAt` |

### Endpoints ajoutés / modifiés (Express)

| Méthode | Route | Comportement |
|---|---|---|
| `POST` | `/api/auth/register` | Renvoie `{ token, refreshToken, expiresIn, user }` et crée une session |
| `POST` | `/api/auth/login` | Renvoie `{ token, refreshToken, expiresIn, user }` et crée une session |
| `POST` | `/api/auth/refresh` | Body `{ refreshToken }` → nouvelle paire `{ token, refreshToken, expiresIn, user }` ; 401 `Session expirée ou révoquée.` si invalide/expiré/réutilisé |
| `POST` | `/api/auth/logout` | Body `{ refreshToken }` → révoque la session ; idempotent (`{ ok: true }`) |
| `POST` | `/api/auth/logout-all` | Authentifié → révoque toutes les sessions de l'utilisateur |
| `POST` | `/api/auth/update-password` | Révoque les autres sessions et renvoie une nouvelle paire de jetons |
| `POST` | `/api/auth/reset-password` | Révoque toutes les sessions de l'utilisateur |
| `PATCH` | `/api/users/:id/status` | Si `isActive: false` → révoque toutes les sessions |
| `DELETE` | `/api/users/:id` | Révoque toutes les sessions |

Toutes les routes de session (`/auth/refresh`, `/auth/logout`, `/auth/logout-all`) sont protégées par un limiteur dédié (60 req/min).
La valeur des jetons n'est jamais écrite dans les logs serveur ni dans les messages d'erreur.

## 2. Changement de schéma documenté

Nouvelle collection `refresh_sessions` (ajout pur, aucune collection existante modifiée) :

```json
{
  "userId": "string",
  "tokenHash": "string (SHA-256 hex, index unique)",
  "familyId": "string (UUID)",
  "createdAt": "Date",
  "expiresAt": "Date (index TTL expireAfterSeconds: 0)",
  "rotatedAt": "Date | null",
  "revokedAt": "Date | null",
  "revokedReason": "string | null",
  "replacedByHash": "string | null"
}
```

Index créés au démarrage (`ensureIndexes` appelé dans `server.js`) : `tokenHash` unique, `userId`, `familyId`, `expiresAt` TTL.

## 3. Fichiers créés / modifiés

### Serveur (Express)

| Fichier | Nature |
|---|---|
| `server/src/tokens.js` | **créé** — génération/hachage, `createSession`, `rotateSession`, `revokeByToken`, `revokeAllForUser`, `revokeFamily` |
| `server/src/refresh_test.js` | **créé** — suite de 30 contrôles (`npm run refresh:test`) |
| `server/src/auth.js` | `sessionPayload(user, refreshToken)` (`token`, `refreshToken`, `expiresIn`, `user`) |
| `server/src/config.js` | `jwtExpiresIn` (défaut `15m`), `refreshTokenTtlDays` (défaut `30`) |
| `server/src/db.js` | index de `refresh_sessions` dans `ensureIndexes()` |
| `server/src/server.js` | appel `ensureIndexes()` au démarrage |
| `server/src/routes.js` | routes refresh/logout/logout-all, `sessionRateLimit`, création de session sur login/register, révocations sur changement/reset mot de passe, désactivation et suppression de compte |
| `server/package.json` | script `refresh:test` |
| `server/.env` (ignoré Git) | `JWT_EXPIRES_IN=15m`, `REFRESH_TOKEN_TTL_DAYS=30` |

### Flutter

| Fichier | Nature |
|---|---|
| `lib/services/token_storage.dart` | Deux clés sécurisées (accès + rafraîchissement) dans Keystore/Keychain, erreurs absorbées sans journaliser les jetons |
| `lib/services/mongo_api_service.dart` | `setToken`/`setRefreshToken`, `clearSession`, `clearMemoryToken`, `tryRefreshSession` (single-flight), `revokeSessionOnServer`, retry unique sur 401 après rafraîchissement |
| `lib/services/auth_service.dart` | Stockage de la paire à la connexion/inscription, `logout` avec révocation serveur, `logoutAllDevices`, `restoreSession` avec rafraîchissement proactif si l'access token manque, purge locale sur 401/403, conservation des jetons si le serveur est injoignable |

## 4. Tests exécutés et résultats bruts

| Commande / contrôle | Résultat |
|---|---|
| `npm run refresh:test` (config normale 15m) | `Refresh token tests: 30 passed, 0 failed` |
| `npm run smoke` (après redémarrage) | `Smoke tests: 33/33 passed` |
| `npm run security:test` (après redémarrage) | `Security tests: 37 passed, 0 failed` |
| Recherche de jetons dans les logs serveur | `0` correspondance (aucun jeton, aucun `refreshToken` journalisé) |
| `flutter analyze` | `No issues found!` |
| `flutter test --dart-define=MONGO_API_URL=http://127.0.0.1:3999` | `136 passed` |
| `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:3000` | APK construit et installé sur Infinix HOT 20 |

### Détail de la suite `refresh_test.js` (30 contrôles)

- Connexion : paire access+refresh, `expiresIn <= 900s`, jeton stocké haché SHA-256, jeton brut absent de la base, TTL de session ≈ `REFRESH_TOKEN_TTL_DAYS`.
- `/auth/me` valide avec l'access token.
- Rotation : nouvelle paire, jeton différent, ancien document marqué `rotatedAt` + `replacedByHash`.
- Réutilisation : ancien jeton rejeté (401), famille entière révoquée (`reuse_detected`), nouveau jeton de la famille rejeté.
- Logout : jeton rejeté après déconnexion.
- Logout-all : deux appareils révoqués.
- Compte désactivé : refresh rejeté (401), réactivation OK.
- Changement de mot de passe : nouvelle paire fonctionnelle, ancien jeton révoqué.
- Jetons vides / invalides : 401 ; logout avec jeton inconnu : idempotent 200.
- Nettoyage : utilisateur temporaire, sessions et jetons de reset supprimés.

### Test réel sur Infinix HOT 20 (TTL temporaire 30s pour provoquer l'expiration)

1. **Connexion athlète** (`test.phone@sportenergy.tn`) : tableau de bord « Bonjour, Phone » ; en base, 1 session active pour l'utilisateur, seul le hash est présent.
2. **Expiration + relance** (arrêt forcé après >30s) : l'application restaure le tableau de bord sans ressaisie. En base : ancienne session `rotatedAt` renseigné, `replacedByHash` = hash de la nouvelle session, nouvelle session active dans la même famille `familyId`.
3. **Déconnexion via l'interface** : session active marquée `revokedAt` + `revokedReason: 'logout'` ; retour à l'écran de connexion.
4. **Relance après déconnexion** : l'application reste sur l'écran de connexion (aucune restauration).
5. `JWT_EXPIRES_IN` restauré à `15m` dans `server/.env`, Express redémarré, suites smoke/security/refresh relancées : toutes au vert.

## 5. Compatibilité

- Les réponses de login/register restent compatibles avec le Flutter existant (`token`, `user` inchangés ; `refreshToken` et `expiresIn` sont des champs additionnels).
- Le fallback local de développement (serveur injoignable) est conservé hors mode release.
- Forte compatibilité API avec le futur module Authentification FastAPI (mêmes routes, mêmes corps, même collection `refresh_sessions`).

## 6. Plan de rollback

1. `git revert <commit du Lot 3>` (restaure les fichiers serveur et Flutter).
2. Redémarrer Express ; relancer `npm run smoke` (33) et `npm run security:test` (37).
3. Aucune migration de données : `refresh_sessions` est une collection nouvelle, isolée. Elle peut être conservée (sans effet sur les anciens jetons JWT 7j) ou supprimée manuellement (`db.refresh_sessions.drop()`) sans impact sur les autres collections.
4. Côté Flutter, rebuild de l'APK avec la version précédente si besoin ; les jetons stockés sous les nouvelles clés sécurisées sont simplement ignorés.

## 7. Risques / points d'attention

- **TTL d'accès réduit à 15m** : les sessions longues dépendent désormais du refresh token (30j glissants via rotation). Si le refresh token est perdu (désinstallation, effacement Keystore), l'utilisateur doit se reconnecter.
- **Limiteur de session** (60 req/min) : un client qui boucle sur `/auth/refresh` consommerait sa marge ; le mécanisme single-flight Flutter empêche les rafraîchissements concurrents.
- **Index TTL** : le balayage MongoDB s'exécute environ toutes les 60s ; une session expirée est de toute façon refusée par `rotateSession` (comparaison `expiresAt <= now`).
- Les deux sessions de test sur le compte `test.phone@sportenergy.tn` (une tournée, une révoquée `logout`) restent en base ; sans effet fonctionnel.
- Aucune fonctionnalité IA / CV / nutrition avancée n'a été touchée pendant ce lot.
