# Database Documentation — Sport Energy (MongoDB)

> Source : code réel (`backend/app/db.py`, `backend/app/indexes.py`,
> `backend/app/routers/*`, `backend/app/athlete/*`, `backend/app/services/*`).
> Base : **MongoDB Atlas**, nom `sport_energy` (`MONGODB_DB`). Aucune valeur
> d'identifiant n'est documentée ici.

---

## 1. Couche d'accès

| Élément | Détail |
| --- | --- |
| Client | `backend/app/db.py` — `get_client()` (PyMongo, `serverSelectionTimeoutMS=5000`, `tz_aware=True`) |
| Règle | `RuntimeError("MONGODB_URI est requis.")` si `MONGODB_URI` est vide |
| Base | `get_db()` → `client[MONGODB_DB]` |
| Fermeture | `close_client()` |
| Config | `backend/app/config.py` : `mongodb_uri`, `mongodb_db` (lus depuis `server/.env`) |

### Mode test hors-ligne

`SPORT_ENERGY_TEST_MODE=mock` → le client PyMongo est remplacé par `mongomock`
(`backend/tests/conftest.py`), **aucune connexion réseau**. C'est le mode utilisé
par la suite `pytest backend/tests`. Voir
[docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md](./docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md)
pour l'explication de l'écart entre tests (mock) et `/api/health` (ping réel).

---

## 2. Collections

### 2.1 Identité & authentification

#### `users`
| Champ | Type | Rôle |
| --- | --- | --- |
| `idUtilisateur` | string (UUID) | Identifiant applicatif stable |
| `nom`, `prenom` | string | Identité |
| `email` | string | Unique (login) |
| `passwordHash` | string (bcrypt) | Mot de passe haché |
| `role` | string | `Athlete`, `Coach`, `Nutritionniste`, `Administrator`… |
| `isActive` | bool | Compte actif |
| `preferences` | object | Préférences libres |
| `profileImage`, `bio` | string \| null | Profil |
| `height`, `weight`, `age`, `gender` | number/string \| null | Attributs physiques |
| `createdAt`, `updatedAt` | datetime | Horodatages |

#### `refresh_sessions`
| Champ | Type | Rôle |
| --- | --- | --- |
| `userId` | string | Propriétaire |
| `tokenHash` | string (SHA-256) | Hash du refresh token (jamais en clair) |
| `familyId` | string (UUID) | Famille de rotation (détection de réutilisation) |
| `createdAt`, `expiresAt` | datetime | Cycle de vie |
| `rotatedAt`, `revokedAt`, `revokedReason` | datetime/string \| null | Révocation |
| `replacedByHash` | string | Chaînage lors de la rotation |

#### `password_resets`
| Champ | Type | Rôle |
| --- | --- | --- |
| `email` | string | Compte concerné |
| `tokenHash` | string (SHA-256) | Jeton de réinitialisation haché |
| `expiresAt` | datetime | Expiration (30 min) |
| `used` | bool | Usage unique |

### 2.2 Données santé (`health_data.py`)

#### `sessions`
`id`, `athlete_id`, `workout_id`, `workout_name`, `completed_at` (ISO string),
`duration_minutes`, `rpe`, `estimated_calories`, `synced_at` (datetime).

#### `meal_logs`
`userId`, `analyzedAt` (ISO), `source`, `foods` (array), `nutritionRange`
(object \| null), `modelVersion`, `consentRef`.

#### `water_tracking`
`userId`, `date` (YYYY-MM-DD), `glasses` (number), `recordedAt`.

### 2.3 Modules athlète (`backend/app/athlete/*`)

#### `athlete_profiles`
`userId`, `nom`, `prenom`, `birthDate`, `gender`, `heightCm`, `currentWeightKg`,
`sportLevel`, `experienceYears`, `sportsPracticed[]`, `personalGoals[]`,
`weeklyAvailability{ daysPerWeek, minutesPerSession, preferredDays[] }`,
`trainingPreferences[]`, `availableEquipment[]`, `dietaryPreferences[]`,
`restrictions[]`, `declaredInjuries[{ zone, description, since }]`,
`shareWithCoach` (bool), `privacy{ visibility }`, `schemaVersion`, `createdAt`,
`updatedAt`.

#### `body_measurements`
`id`, `userId`, `type` (enum), `value`, `unit`, `measuredDate` (YYYY-MM-DD),
`measuredAt` (datetime), `source`, `isEstimated` (bool), `validationStatus`,
`deviceId`, `batchId`, `notes`, `createdAt`, `updatedAt`.

#### `fitness_goals`
`id`, `userId`, `type`, `title`, `description`, `startDate`, `targetDate`,
`startValue`, `currentValue`, `targetValue`, `unit`, `status`,
`progressPercent`, `progressHistory[{ date, value, percent, note, recordedAt }]`,
`evaluation{ feasible, realistic, weeklyRate, … }`, `completedAt`, `createdAt`,
`updatedAt`.

#### `athlete_activity_history`
`id`, `userId`, `activityType`, `source`, `sourceId`, `performedAt`,
`durationMinutes`, `caloriesBurned`, `intensity`, `muscleGroups[]`, `notes`,
`createdAt`.

#### `athlete_assessments`
`id`, `userId`, `level`, `levelLabel`, `computedLevel`, `score`,
`dimensions{ experience, frequency, consistency, volume, goalAlignment, capabilities }`,
`programTier`, `volumeGuidance{ weeklySessions, sessionMinutes, intensity }`,
`explanation[]`, `inputs`, `engine`, `isDeterministic`, `previousLevel`,
`assessedAt`. _(Index `user_assessments_recent` déclaré — voir §3.)_

#### `training_programs`
`id`, `userId`, `version` (int), `label`, `note`, `status`, `isActive` (bool),
`engine`, `plan` (object complet du programme), `createdAt`, `updatedAt`,
`supersededAt`.

### 2.4 Computer Vision (`backend/app/cv/*`)

#### `cv_sessions`
`userId`, `exerciseId`, `exerciseName`, `source`, `startedAt`, `endedAt`,
`durationSeconds`, `repetitions`, `holdSeconds`, `amplitudeDegrees`,
`meanRepAmplitudeDegrees`, `qualityScore`, `qualityLabel`,
`errors[{ code, label, count }]`, `confidence`, `validFrames`, `totalFrames`,
`incompleteAttempts`, `method`, `modelVersion`, `createdAt`.

### 2.5 Catalogues (lecture seule côté backend)

| Collection | Champs principaux | Alimentation |
| --- | --- | --- |
| `exercises` | `id`, `name`, `name_fr`, `category`, `equipment`, `difficulty`, `primary_muscles[]`, `secondary_muscles[]`, `mechanic`, `instructions[]` | seed (`server/src/seed.js`), pipeline données |
| `videos` | `exercise_id`, `split`, `is_main`, `catalog_match` | pipeline vidéos |
| `foods` | `id`/`source_code`, `name`, `description`, `type` (`ciqual`\|`curated_dish`), `group`, `subgroup`, `kcal_100g`, `protein_100g`, `carbs_100g`, `fat_100g`, `default_portion_g`, `source`, `license` | CIQUAL 2025 |
| `feature_content` | `feature`, `locale`, `target_role`, `is_published`, `sort_order`, `content_key`, `payload` | seed |

### 2.6 IA (`backend/app/services/ai_quota.py`)

#### `ai_usage`
`scope` (`user`\|`ip`), `key` (userId ou IP), `day` (YYYY-MM-DD), `count`
(`$inc`), `createdAt` (`$setOnInsert`), `updatedAt`. Clé d'unicité
`(scope, key, day)`.

### 2.7 Médias (`backend/app/services/media_catalog_service.py`)

> Index créés dynamiquement par `MediaCatalogService.ensure_indexes()` (absents de
> `indexes.py`).

#### `exercise_media`
`mediaId`, `exerciseId`, `assetId`, `version`, `title`, `description`,
`category`, `difficulty`, `targetMuscles[]`, `equipment[]`, `mediaType`,
`media{ provider, bucket, storageKey, thumbnailKey, mimeType, durationSeconds, fileSize, resolution, codec, sha256, streamingType, uploadedAt, storageVerifiedAt }`,
`variants[]`, `thumbnail`, `rights` (droits), `productionApproved`,
`productionApprovedBy`, `productionApprovedAt`, `sourceType`, `pinId`,
`pinterestUrl`, `originalSourceUrl`, `sourceThumbnailUrl`, `creatorStatus`,
`retentionMode`, `downloadStatus`, `importStatus`, `validationStatus`,
`categoryHeuristicOnly`, `durationLabel`, `migrationStatus`,
`verificationHistory[]`, `auditHistory[]`, `createdAt`, `updatedAt`.

#### `media_usage_monthly`
`month` (YYYY-MM), `egressBytes` (`$inc`), `downloads` (`$inc`), `createdAt`.

#### `media_audit_log`
`mediaId`, `action`, `at`, `by`, `details`.

---

## 3. Index (`backend/app/indexes.py`)

Index appliqués **manuellement** (jamais au démarrage) via
`python backend/scripts/ensure_indexes_cli.py --dry-run` puis `--apply`
(idempotent, non destructif). Liste exacte :

| Collection | Index | Unique |
| --- | --- | --- |
| `users` | `email` (`uniq_user_email`) | oui |
| `users` | `idUtilisateur` (`uniq_user_id`) | oui |
| `refresh_sessions` | `tokenHash` (`uniq_refresh_token_hash`) | oui |
| `refresh_sessions` | `(userId, revokedAt)` (`user_active_sessions`) | non |
| `refresh_sessions` | `(familyId, revokedAt)` (`family_active_sessions`) | non |
| `password_resets` | `(tokenHash, used)` (`password_reset_token`) | non |
| `sessions` | `id` (`uniq_session_id`) | oui |
| `sessions` | `(athlete_id, completed_at desc)` (`athlete_sessions_recent`) | non |
| `meal_logs` | `(userId, analyzedAt desc)` (`user_meals_recent`) | non |
| `water_tracking` | `(userId, date)` (`uniq_user_water_day`) | oui |
| `body_measurements` | `id` (`uniq_measurement_id`) | oui |
| `body_measurements` | `(userId, type, measuredAt desc)` (`user_measurements_recent`) | non |
| `body_measurements` | `(userId, type, measuredDate)` (`user_measurements_date_range`) | non |
| `fitness_goals` | `id` (`uniq_goal_id`) | oui |
| `fitness_goals` | `(userId, status, targetDate)` (`user_goals_status`) | non |
| `athlete_activity_history` | `(userId, performedAt desc)` (`user_activity_recent`) | non |
| `athlete_activity_history` | `(userId, source, sourceId)` (`user_activity_source`) | non |
| `athlete_assessments` | `(userId, assessedAt desc)` (`user_assessments_recent`) | non |
| `athlete_profiles` | `userId` (`uniq_athlete_profile_user`) | oui |
| `training_programs` | `id` (`uniq_training_program_id`) | oui |
| `training_programs` | `(userId, isActive)` (`user_active_program`) | non |
| `training_programs` | `(userId, version desc)` (`user_program_versions`) | non |
| `cv_sessions` | `(userId, endedAt desc)` (`user_cv_sessions_recent`) | non |
| `cv_sessions` | `(userId, exerciseId)` (`user_cv_sessions_exercise`) | non |
| `feature_content` | `(feature, locale, target_role, is_published, sort_order)` (`feature_content_lookup`) | non |
| `exercises` | `id` (`uniq_exercise_id`) | oui |
| `exercises` | `category`, `equipment`, `difficulty` | non |
| `videos` | `exercise_id` (`video_exercise`), `split` (`video_split`) | non |
| `foods` | `type` (`food_type`) | non |
| `ai_usage` | `(scope, key, day)` (`uniq_ai_usage_day`) | oui |

---

## 4. Relations (logiques, non contraintes par le moteur)

- `users.idUtilisateur` ↔ (`refresh_sessions.userId`, `athlete_profiles.userId`,
  `body_measurements.userId`, `fitness_goals.userId`,
  `athlete_activity_history.userId`, `training_programs.userId`,
  `cv_sessions.userId`, `meal_logs.userId`, `water_tracking.userId`,
  `athlete_assessments.userId`).
- `sessions.athlete_id` ↔ identifiant athlète (convention `athlete_id`).
- `training_programs.plan` référence des `exercises.id`.
- `exercise_media.exerciseId` ↔ `exercises.id`.
- MongoDB ne garantissant pas les clés étrangères, l'intégrité est assurée par
  les services (validation + index uniques).

---

## 5. Cohérence documentaire (Phase 1)

- `docs/phase-3/PHASE_3_MONGODB_SCHEMA.md` couvre fidèlement les 5 collections
  Phase 3 mais est **incomplet** (ne couvre pas les collections antérieures,
  IA, CV, média).
- **Index complétés** : `athlete_assessments` (`user_assessments_recent`) et
  `password_resets` (`password_reset_token`) étaient utilisés sans index déclaré ;
  ils sont désormais ajoutés à `indexes.py` (additif, non destructif ; à appliquer
  via la CLI).
- `exercise_media`, `media_usage_monthly`, `media_audit_log` : index gérés
  dynamiquement par le service média (hors `indexes.py`).

---

## 6. Renvois

- Routes manipulant ces collections : [API_DOCUMENTATION.md](./API_DOCUMENTATION.md)
- Architecture globale : [ARCHITECTURE.md](./ARCHITECTURE.md)
- Diagnostic de connexion : [docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md](./docs/MONGODB_CONNECTIVITY_DIAGNOSIS.md)
