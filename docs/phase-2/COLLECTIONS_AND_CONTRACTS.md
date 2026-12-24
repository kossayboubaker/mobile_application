# Collections MongoDB et contrats API existants (référence Express)

Source de vérité : `server/src/routes.js`, `server/src/auth.js`, `server/src/db.js`, `server/src/seed.js`.
Base Atlas : `sport_energy` (MongoDB 8.0.40). Aucun secret dans ce document.

## 1. Collections

| Collection | Usage | Champs principaux | Index (`ensureIndexes`) |
|---|---|---|---|
| `users` | Comptes | `idUtilisateur` (UUID), `nom`, `prenom`, `email`, `passwordHash` (bcrypt), `role`, `createdAt`, `isActive`, `preferences`, `profileImage`, `bio`, `height`, `weight`, `age`, `gender`, `updatedAt?` | `email` unique |
| `exercises` | Catalogue exercices | `id`, `name`, `name_fr`, `category`, `difficulty`, `equipment`, `muscleGroups[]`, `instructions[]`, `primary_muscles[]`, `secondary_muscles[]`, `sort_order`, `updatedAt`, `image{...}`, `video{...}`, `local_video{...}`, crédits `metadata*` | `name`, `name_fr`, `category`, `equipment`, `difficulty` |
| `foods` | Catalogue nutrition | `id`, `food_id`, `type` (`ciqual`/`curated_dish`), `name`, `group`, `subgroup`, `kcal_100g`, `protein_100g`, `carbs_100g`, `fat_100g`, `sugars_100g`, `fibers_100g`, `source`, `nutrition_verified`, `updatedAt` | `name`, `source` |
| `videos` | Médias exercices | `video_id`, `exercise_id`, `title`, `category`, `difficulty`, `url`, `local_url`, `local_file`, `duration_seconds`, `width`, `height`, `sha256`, `license*`, `author`, `attribution`, `is_main`, `catalog_match`, `split`, `updatedAt` | `exercise_id` |
| `feature_content` | Contenus éditoriaux | `feature`, `content_key`, `locale`, `target_role`, `is_published`, `sort_order`, `payload`, `published_at`, `updated_at` | `(feature, locale, target_role, sort_order)` `feature_content_lookup` |
| `publications` | Fil social | `authorId`, `authorName`, `authorRole`, `content`, `imageUrl`, `workoutId`, `tags[]`, `likes[]`, `createdAt` | `createdAt` desc |
| `publication_comments` | Commentaires | `publicationId` (string ObjectId), `authorId`, `authorName`, `authorRole`, `text`, `createdAt` | — |
| `sessions` | Séances complétées (santé) | `id` (client), `athlete_id`, `workout_id`, `workout_name`, `completed_at`, `duration_minutes`, `rpe`, `estimated_calories`, `synced_at` | `(athlete_id, completed_at desc)` |
| `meal_logs` | Repas (santé) | `userId`, `analyzedAt`, `source`, `foods[]`, `nutritionRange?`, `modelVersion`, `consentRef` | `(userId, analyzedAt desc)` |
| `water_tracking` | Hydratation (santé) | `userId`, `date` (`YYYY-MM-DD`), `glasses`, `recordedAt` | `(userId, date)` unique |
| `password_resets` | Réinitialisation (transitoire) | `email`, `tokenHash` (SHA-256), `expiresAt` (30 min), `used` | — (non sauvegardée : données éphémères) |

Nouveauté Phase 2 prévue (Lot 3) : `refresh_sessions` (jetons de rafraîchissement hachés, révocables). Voir rapport du Lot 3.

## 2. Règles transverses

- **JWT** : HS256, secret `JWT_SECRET`, claims `sub` (`idUtilisateur`), `email`, `role`, durée `JWT_EXPIRES_IN` (7 j par défaut).
- `optionalAuth` recharge l'utilisateur en base ; `isActive === false` → jeton ignoré (401 si route protégée).
- `requireAuth` → 401 `{ error: 'Authentification requise.' }`.
- `requireRole(...)` → 403 `{ error: 'Accès refusé pour ce rôle.' }` ; admin = rôle `admin|administrator|superuser` toujours autorisé.
- Erreurs : `{ error: string }`. JSON invalide 400, payload > 8 Mo 413, route inconnue 404, erreur serveur 500.
- Rate limiting Express (mémoire) : login 10/min, register 30/h, reset 5/min, directory 120/min, IA 30/min ; 429 + `Retry-After`.
- Réponse utilisateur publique (`publicUser`) : jamais `passwordHash` ni `_id`.
- `withId(doc)` : `{ id: String(_id), ...resteSansPasswordHashNi_id }`.
- Médias : `/media/videos/*` servi statiquement ; `/media/processed` non servi.

## 3. Contrats endpoint par endpoint (Express)

### Santé / ML / Admin

| Méthode | Chemin | Auth | Rôle | Contrat |
|---|---|---|---|---|
| GET | `/api/health` | non | — | `{ ok, dbConnected, service, database, collections{exercises,foods,videos,publications,users,featureContent}, ai{provider,configured,model}, ml{...}, timestamp }` |
| GET | `/api/ml/report` | oui | Admin | Rapport JSON local (`data/processed/ml_report.json`), 404 si absent |

### Lecture catalogue

| Méthode | Chemin | Auth | Contrat |
|---|---|---|---|
| GET | `/api/exercises` | non | Query `limit` (défaut 50, max 200), `offset`, `q` (name/name_fr/category, insensible casse), `category`, `equipment`, `difficulty`, `muscle` (primary/secondary). Réponse `{ items: withId[], total, limit, offset }` |
| GET | `/api/exercises/:id` | non | `{ exercise: withId }` ou 404 `Exercice introuvable.` |
| GET | `/api/videos` | non | Query `limit`/`offset`, `exerciseId`, `split`, `primary=true`, `mapped=true` → `{ items, total, limit, offset }` |
| GET | `/api/feature-content` | non | Query `feature` (requis sinon 400), `locale` (défaut `fr`), `role` (défaut `all`). Filtre `is_published != false`, tri `sort_order`. `{ items: [{feature,content_key,locale,target_role,sort_order,payload}] }` |
| GET | `/api/foods` | non | Query `limit`/`offset`, `type`, `q` (name/description/group) → `{ items, total, limit, offset }` |

### Authentification

| Méthode | Chemin | Auth | Corps / Query | Réponse |
|---|---|---|---|---|
| POST | `/api/auth/register` | non (rate 30/h) | `{nom, prenom, email, password(≥8), role?, preferences?, profileImage?, bio?}`. Rôles auto-inscription : `Athlete`, `Coach`, `Nutritionniste`, `Nutritionist`→`Nutritionniste` ; sinon `Athlete`. Email normalisé minuscule. | 201 `{ token, user }` ; 400/409 |
| POST | `/api/auth/login` | non (rate 10/min) | `{email, password}` | 200 `{ token, user }` ; 400 ; 401 `E-mail ou mot de passe incorrect.` ; 403 `Compte désactivé.` |
| GET | `/api/auth/me` | oui | — | `{ user }` ; 401 |
| POST | `/api/auth/update-password` | oui | `{password(≥8)}` | `{ message: 'Mot de passe mis à jour.' }` |
| POST | `/api/auth/forgot-password` | non (rate 5/min) | `{email}` | 200 message générique (jamais de jeton renvoyé/journalisé) |
| POST | `/api/auth/reset-password` | non (rate 5/min) | `{token, password(≥8)}` | 200 ou 400 `Jeton invalide ou expiré.` ; jeton à usage unique 30 min |

### Utilisateurs / profils / rôles

| Méthode | Chemin | Auth | Rôle | Contrat |
|---|---|---|---|---|
| GET | `/api/users/directory` | oui (rate 120/min) | tout rôle | Query `role` (insensible casse, `all` = tous) ; actifs uniquement, tri `createdAt` desc, max 200 ; champs sans email : `idUtilisateur,nom,prenom,role,createdAt,isActive,profileImage,bio,height,weight,age,gender` |
| GET | `/api/users` | oui | Admin | `{ items: publicUser[] }`, max 500 |
| POST | `/api/users` | oui | Admin | `{nom,prenom,email,password(≥8) ou passwordHash bcrypt valide,role}` ; rôle parmi `ASSIGNABLE_ROLES` sinon `Athlete` ; 201 `{ user }` ; 409 si email existant |
| PATCH | `/api/users/:id/role` | oui | Admin | `{role}` validé dans `ASSIGNABLE_ROLES` ; `{ user }` / 400 / 404 |
| PATCH | `/api/users/:id/status` | oui | Admin | `{isActive: boolean}` ; `{ user }` / 400 / 404 |
| DELETE | `/api/users/:id` | oui | Admin | Interdit sur soi-même (400) ; `{ ok: true }` / 404 |

`ASSIGNABLE_ROLES` : `Athlete, Coach, Nutritionniste, Doctor, Physiotherapist, Administrator, Superuser, Club Manager, Manager`.

### Publications (reste sur Express en Phase 2)

| Méthode | Chemin | Auth | Contrat |
|---|---|---|---|
| GET | `/api/publications` | optionnelle | Query `limit` (30, max 100), `offset`, `authorId`, `q` → `{ items: serializePublication[], total, limit, offset }` |
| POST | `/api/publications` | oui | `{content 1..2000, imageUrl? https ≤1000, tags? ≤5, workoutId?}` → 201 `{ publication }` |
| POST | `/api/publications/:id/like` | oui | Bascule like → `{ liked, likesCount }` ; 400 id invalide ; 404 |
| GET | `/api/publications/:id/comments` | non | `{ items: [{id, authorName, authorRole, text, createdAt}] }` max 100 |
| POST | `/api/publications/:id/comments` | oui | `{text 1..500}` → 201 `{ comment }` ; 404 publication |
| DELETE | `/api/publications/:id` | oui | Auteur ou admin ; supprime commentaires liés → `{ deleted: true }` ; 403 sinon |

### Sessions / repas / hydratation (ownership strict)

| Méthode | Chemin | Auth | Contrat |
|---|---|---|---|
| POST | `/api/sessions` | oui | `{ id (requis), athlete_id/athleteId?, workout_id/workoutId?, workout_name/workoutName?, completed_at/completedAt?, duration_minutes/durationMinutes?, rpe?, estimated_calories/estimatedCalories? }`. Identifiant étranger → 403 ; `id` déjà pris par un autre athlète → 409 ; upsert sur `(id, athlete_id=self)` → 201 `{ session }` |
| GET | `/api/sessions` | oui | Query `athleteId`/`athlete_id` étranger → 403 ; `limit` (30, max 200) ; tri `completed_at` desc → `{ items: withId[] }` |
| POST | `/api/meals` | oui | `userId` étranger → 403 ; `{analyzedAt?, source?, foods?, nutritionRange?, modelVersion?, consentRef?}` forcé sur l'utilisateur courant → 201 `{ meal: {id, ...doc} }` |
| GET | `/api/meals` | oui | `userId` étranger → 403 ; tri `analyzedAt` desc, max 100 → `{ items }` |
| POST | `/api/water` | oui | `userId` étranger → 403 ; `{date YYYY-MM-DD, glasses ≥ 0}` ; upsert `(userId, date)` → `{ userId, date, glasses }` ; 400 sinon |
| GET | `/api/water` | oui | `userId` étranger → 403 ; `date` requise ; `{ userId, date, glasses: doc?.glasses || 0 }` |

### Nutrition / IA (Express conservé, IA hors périmètre Phase 2)

| Méthode | Chemin | Auth | Contrat |
|---|---|---|---|
| POST | `/api/nutrition/search` | non (rate IA) | `{source: 'ciqual'|'openfoodfacts', query, barcode?}` — recherche déterministe CIQUAL ou lookup OFF |
| GET | `/api/nutrition/barcode/:barcode` | non (rate IA) | Lookup code-barres Open Food Facts |
| POST | `/api/ai/ask` | non (rate IA) | `{question}` → RAG local + garde-fou sécurité (`model: 'safety-guardrail'` si détresse/douleur) |
| POST | `/api/ai/calories` | non (rate IA) | `{dishes:[{name, portionG}]}` → calcul déterministe CIQUAL |
| POST | `/api/ai/meal-analysis` | non (rate IA) | `{imageDataUrl}` → analyse photo repas |

## 4. Modules Lot 4 sans endpoint Express dédié

Constat d'audit : les modules **Coach et programmes** (7) et **Nutritionniste et médecin** (8) n'ont pas d'API HTTP dans Express ; leurs données sont locales (SQLite Flutter : `training_programs`, `teams`, etc.) et l'annuaire repose sur `GET /api/users/directory?role=Coach|Nutritionniste|Doctor`. La migration FastAPI reproduira donc l'annuaire et les rôles ; aucune route supplémentaire n'est inventée sans décision propriétaire. Le module **Administration et statistiques** (9) se limite à `/health`, `/ml/report`, `/users*` côté Express.

## 5. Correspondance Flutter → API (compatibilité)

| Service Flutter | Endpoint(s) |
|---|---|
| `auth_service.dart` | `/auth/login`, `/auth/register`, `/auth/me`, `/auth/forgot-password`, `/auth/update-password` |
| `admin_service.dart` | `/users`, `/users/:id`, `/users/:id/role`, `/users/:id/status` |
| `user_directory_repository.dart` | `/users/directory` |
| `publication_service.dart` | `/publications*` |
| `session_sync_repository.dart` | `/sessions` (POST/GET, `auth: true`) |
| `feature_content_repository.dart` | `/feature-content` |
| `ai_proxy_service.dart` / `meal_analysis_service.dart` | `/ai/ask`, `/ai/calories`, `/ai/meal-analysis`, `/nutrition/search` |
| `exercise_catalog_repository.dart` | URLs `/media/videos/*` (base API) + catalogue local |
| Repas / eau / repas plan | stockage local SQLite (pas d'appel HTTP constaté) |
