# PHASE 3 — Schéma MongoDB

**Base** : `sport_energy` (MongoDB Atlas, MongoDB 8.0.40) — accès via `backend/app/db.py` (`get_db()`).
**Principe** : collections **nouvelles et additives uniquement**. Aucune collection existante
(`users`, `sessions`, `meal_logs`, `water_tracking`, `exercises`, `foods`, `videos`,
`feature_content`, `refresh_sessions`, …) n'est supprimée, renommée ou restructurée.
Aucun script de migration n'a été exécuté en Phase 3.

> Ce document décrit le schéma réellement écrit par le code FastAPI Phase 3. Le modèle
> fonctionnel et les règles métier détaillées figurent dans `PHASE_3_DATA_MODEL.md`.

## 1. Vue d'ensemble

| Collection | Étape | Clé fonctionnelle | Écriture | Lecture |
|---|---|---|---|---|
| `athlete_profiles` | 1 | `userId` (unique, 1 document/athlète) | upsert | athlète, Admin, Coach si `shareWithCoach` |
| `body_measurements` | 2 | `id` (UUID hex) | insert / delete propriétaire | athlète uniquement |
| `fitness_goals` | 3 | `id` (UUID hex) | insert / update statut | athlète uniquement |
| `athlete_activity_history` | 4 | `id` (UUID hex) ; `(userId, source, sourceId)` pour la projection | insert manuel / upsert projection | athlète uniquement |
| `athlete_assessments` | 4 | `id` (UUID hex), historique append-only | insert | athlète uniquement |

**Liaison avec l'existant** : `userId` = `users.idUtilisateur` (identifiant de l'utilisateur
authentifié, issu du JWT). La collection `users` n'est **jamais** modifiée par la Phase 3 ; elle
est lue (`db.users.findOne({idUtilisateur})`) uniquement pour compléter un profil lu par un Admin.

**Confidentialité** : chaque document appartient à un athlète (`userId`). Aucune collection Phase 3
n'est exposée par une route publique. `athlete_profiles.privacy.visibility = "private"` par défaut.

**Dates** : dates calendaires `YYYY-MM-DD` en chaînes (`birthDate`, `measuredDate`, `startDate`,
`targetDate`, `progressHistory[].date`, `evaluation` non datée) ; horodatages stockés en
`datetime` UTC (`createdAt`, `updatedAt`, `measuredAt`, `performedAt`, `completedAt`,
`assessedAt`, `progressHistory[].recordedAt`) et sérialisés en ISO 8601 UTC avec millisecondes
(`...000Z`).

## 2. Collection `athlete_profiles`

Un document par athlète, créé/mis à jour par `PUT`/`PATCH /api/athlete/profile` (upsert atomique
sur `{userId}`). Champs stockés :

| Champ | Type | Notes |
|---|---|---|
| `userId` | string | `idUtilisateur`, forcé serveur |
| `nom`, `prenom` | string | repris de `users` si absents |
| `birthDate` | string `YYYY-MM-DD` \| null | âge 5–120 ans |
| `gender` | enum \| null | `male`, `female`, `other`, `prefer_not_to_say` |
| `heightCm` | number \| null | 50–280 |
| `currentWeightKg` | number \| null | 2–650 ; synchronisé par les mesures `weight` |
| `sportLevel` | enum \| null | `beginner`…`professional` |
| `experienceYears` | number \| null | 0–70 |
| `sportsPracticed` | string[] | |
| `personalGoals` | enum[] | sous-ensemble des 7 types d'objectifs |
| `weeklyAvailability` | objet \| null | `{daysPerWeek, minutesPerSession, preferredDays[]}` |
| `trainingPreferences` | string[] | |
| `availableEquipment` | string[] | |
| `dietaryPreferences` | string[] | |
| `restrictions` | string[] | |
| `declaredInjuries` | objet[] | `{zone, description?, since?}` |
| `shareWithCoach` | bool | défaut `false` |
| `privacy` | objet | `{visibility: "private"}` |
| `schemaVersion` | int | `1` |
| `createdAt`, `updatedAt` | datetime UTC | `createdAt` conservé entre mises à jour |

**Non stockés (calculés à la volée)** : `age`, `bmi`, `bmiCategory` / interprétation,
`profileCompleteness`, `completed`.

**Index recommandés** : `{userId: 1}` unique ; `{updatedAt: -1}`.

## 3. Collection `body_measurements`

Un document par mesure élémentaire. Champs stockés (`_insert_doc`) :

| Champ | Type | Notes |
|---|---|---|
| `id` | string | UUID hex |
| `userId` | string | propriétaire |
| `type` | enum | `weight`, `height`, `bmi`, `waist`, `chest`, `arms`, `thighs`, `body_fat_percent`, `muscle_mass` |
| `value` | number | bornes par type (voir `PHASE_3_DATA_MODEL.md` § 3.1) |
| `unit` | enum | `kg`, `cm`, `%`, `kg/m2` — imposée par le type |
| `measuredDate` | string `YYYY-MM-DD` | date de la mesure |
| `measuredAt` | datetime UTC | tri chronologique |
| `source` | enum | `manual`, `manual_correction`, `camera_estimate_confirmed`, `camera_estimate`, `connected_device` |
| `isEstimated` | bool | `true` pour `bmi` et `camera_estimate` |
| `validationStatus` | enum | `validated`, `pending`, `rejected` |
| `deviceId` | string \| null | appareil connecté (préparé) |
| `batchId` | string \| null | lot de saisie multi-mesures |
| `notes` | string \| null | ≤ 200 car. |
| `createdAt`, `updatedAt` | datetime UTC | |

**Règles d'écriture** :
- `bmi` n'est jamais saisi : document `bmi` créé par `_compute_and_store_bmi` lors d'un lot
  contenant `weight` ou `height` (dernier poids/taille connus, `isEstimated: true`, note
  explicative) ; borné 8–80.
- Une mesure simple `weight`/`height` met à jour `athlete_profiles.currentWeightKg`/`heightCm`
  (`$set` + `updatedAt`) si le profil existe.
- Suppression : `DELETE` supprime le document de mesure du propriétaire uniquement (`userId`
  dans le filtre de recherche).

**Index recommandés** : `{userId: 1, type: 1, measuredAt: -1}` ;
`{userId: 1, measuredAt: -1}` ; `{id: 1}` unique ; `{batchId: 1}`.

## 4. Collection `fitness_goals`

Un document par objectif. Champs stockés :

| Champ | Type | Notes |
|---|---|---|
| `id` | string | UUID hex |
| `userId` | string | propriétaire |
| `type` | enum | `weight_loss`, `muscle_gain`, `fat_loss`, `strength`, `endurance`, `fitness_maintenance`, `general_wellness` |
| `title` | string | 1–100 |
| `description` | string \| null | ≤ 500 |
| `startDate` | string `YYYY-MM-DD` | défaut aujourd'hui |
| `targetDate` | string `YYYY-MM-DD` | > `startDate` |
| `startValue`, `currentValue`, `targetValue` | number \| null | |
| `unit` | string \| null | `kg` imposé pour les objectifs de poids |
| `status` | enum | `active`, `achieved`, `paused`, `cancelled` |
| `progressPercent` | number | 0–100 |
| `progressHistory` | objet[] | `{date, value, percent, note, recordedAt}` |
| `evaluation` | objet | `{feasible, realistic, weeklyRate, weeklyRateUnit, weeksRemaining, durationWeeks, message, warnings[]}` |
| `completedAt` | datetime UTC \| null | renseigné au passage `achieved` |
| `createdAt`, `updatedAt` | datetime UTC | |

**Statut expiré** : non écrit en base ; calculé à la sérialisation (`effectiveStatus: "expired"`,
`expired: true`) quand `status == "active"` et `targetDate < aujourd'hui`.

**Pas de suppression** : l'annulation passe `status` à `cancelled`.

**Index recommandés** : `{userId: 1, status: 1, targetDate: 1}` ; `{id: 1}` unique ;
`{userId: 1, targetDate: 1}`.

## 5. Collection `athlete_activity_history`

Événements d'activité normalisés pour les statistiques et la classification. **Ne remplace pas
`sessions`** : les séances terminées y sont projetées de façon idempotente à chaque lecture
(agrégat ou liste) sans toucher à `sessions`.

| Champ | Type | Notes |
|---|---|---|
| `id` | string | UUID hex (saisie manuelle ; absent des documents issus de projection) |
| `userId` | string | propriétaire |
| `activityType` | enum | `workout`, `cardio`, `strength`, `mobility`, `walk`, `run`, `cycle`, `other` |
| `source` | enum | `manual`, `session_sync`, `program` |
| `sourceId` | string \| null | id de la séance (`sessions.id` ou `_id`) pour `session_sync` |
| `performedAt` | datetime UTC | date/heure de l'activité |
| `durationMinutes` | number | 0–600 |
| `caloriesBurned` | number \| null | ≥ 0 |
| `intensity` | enum \| null | `light`, `moderate`, `vigorous` |
| `muscleGroups` | string[] | |
| `notes` | string \| null | ≤ 300 |
| `createdAt` | datetime UTC | `$setOnInsert` pour la projection |

**Projection `sessions` → `athlete_activity_history`** (`project_sessions`) :
- filtre `sessions.athlete_id == userId` ;
- `performedAt` = `completed_at` sinon `synced_at` ; séances sans date ignorées ;
- `durationMinutes` = `duration_minutes` (≥ 0) ; `caloriesBurned` = `estimated_calories` (≥ 0) ;
- `activityType` déduit de `workout_name` par mots-clés (course/running/jogging → `run`,
  marche/walk → `walk`, vélo/bike/cycle → `cycle`, mobilité/yoga/étirement → `mobility`,
  force/musculation → `strength`, cardio/hiit/natation → `cardio`, sinon `workout`) ;
- `intensity` déduit de `rpe` (≥ 8 `vigorous`, ≥ 5 `moderate`, sinon `light`) ;
- upsert idempotent sur `{userId, source: "session_sync", sourceId}` — aucune donnée de `sessions`
  n'est modifiée ni supprimée.

**Index recommandés** : `{userId: 1, performedAt: -1}` ; index unique partiel
`{userId: 1, source: 1, sourceId: 1}` avec filtre `{sourceId: {$type: "string"}}` (sécurise
l'idempotence de la projection).

## 6. Collection `athlete_assessments`

Historique append-only des classifications (une évaluation = un document, jamais écrasé).

| Champ | Type | Notes |
|---|---|---|
| `id` | string | UUID hex |
| `userId` | string | propriétaire |
| `level` | enum | niveau retenu (`beginner`…`professional`) |
| `levelLabel` | string | libellé français |
| `computedLevel` | enum | niveau brut issu du score (avant plancher déclaré) |
| `score` | number | 0–100 (1 décimale) |
| `dimensions` | objet | `{experience, frequency, consistency, volume, goalAlignment, capabilities}` (0–100) |
| `programTier` | string | `discovery`, `foundation`, `progression`, `performance`, `elite` |
| `volumeGuidance` | objet | `{weeklySessions, sessionMinutes, intensity}` |
| `explanation` | string[] | facteurs lisibles en français |
| `inputs` | objet | `{declaredLevel, experienceYears, sessions30d, sessions90d, weeksTracked30d, activeWeeks30d, regularityPercent30d, sessionsPerWeek30d, targetDaysPerWeek, activeGoalsCount}` |
| `engine` | string | `rule-based-v1` |
| `isDeterministic` | bool | `true` |
| `previousLevel` | enum \| null | niveau de l'évaluation précédente |
| `assessedAt` | datetime UTC | horodatage serveur |

**Évaluation à la volée** : `GET /classification/current` calcule sans persister
(`id: null`, `persisted: false`) si aucun document n'existe ; `POST /classification/evaluate`
persiste (`201`).

**Index recommandés** : `{userId: 1, assessedAt: -1}` ; `{id: 1}` unique.

## 7. Index MongoDB

L'application **ne crée aucun index automatiquement** (aucun appel `create_index` dans le code
Phase 3, afin de ne pas modifier le cluster sans validation). Les index ci-dessus sont des
spécifications recommandées, à provisionner dans Atlas par le propriétaire :

```javascript
// athlete_profiles
db.athlete_profiles.createIndex({ userId: 1 }, { unique: true })
db.athlete_profiles.createIndex({ updatedAt: -1 })

// body_measurements
db.body_measurements.createIndex({ userId: 1, type: 1, measuredAt: -1 })
db.body_measurements.createIndex({ userId: 1, measuredAt: -1 })
db.body_measurements.createIndex({ id: 1 }, { unique: true })
db.body_measurements.createIndex({ batchId: 1 })

// fitness_goals
db.fitness_goals.createIndex({ userId: 1, status: 1, targetDate: 1 })
db.fitness_goals.createIndex({ id: 1 }, { unique: true })

// athlete_activity_history
db.athlete_activity_history.createIndex({ userId: 1, performedAt: -1 })
db.athlete_activity_history.createIndex(
  { userId: 1, source: 1, sourceId: 1 },
  { unique: true, partialFilterExpression: { sourceId: { $type: "string" } } }
)

// athlete_assessments
db.athlete_assessments.createIndex({ userId: 1, assessedAt: -1 })
```

Sans ces index, les requêtes restent correctes (filtrage applicatif sur `userId` + tri
en mémoire ou scan) ; l'index unique `{userId}` sur `athlete_profiles` et `{id}` sur les
collections à `id` sont toutefois recommandés avant toute mise en charge.

## 8. Exemples de documents

### `athlete_profiles`
```json
{
  "userId": "u_abc123",
  "nom": "Phone", "prenom": "Test",
  "birthDate": "1998-05-12",
  "gender": "male",
  "heightCm": 178.0,
  "currentWeightKg": 78.5,
  "sportLevel": "intermediate",
  "experienceYears": 4,
  "sportsPracticed": ["running", "strength"],
  "personalGoals": ["weight_loss", "endurance"],
  "weeklyAvailability": { "daysPerWeek": 4, "minutesPerSession": 60, "preferredDays": ["mon", "wed", "fri", "sat"] },
  "trainingPreferences": ["gym", "cardio"],
  "availableEquipment": ["dumbbells", "machines"],
  "dietaryPreferences": ["balanced"],
  "restrictions": [],
  "declaredInjuries": [],
  "shareWithCoach": false,
  "privacy": { "visibility": "private" },
  "schemaVersion": 1,
  "createdAt": { "$date": "2026-12-24T09:00:00.000Z" },
  "updatedAt": { "$date": "2026-12-24T09:30:00.000Z" }
}
```

### `body_measurements`
```json
{
  "id": "9f2c4e1a7b8d4c3e9a1b2c3d4e5f6a7b",
  "userId": "u_abc123",
  "type": "weight",
  "value": 78.2,
  "unit": "kg",
  "measuredDate": "2026-12-24",
  "measuredAt": { "$date": "2026-12-24T08:00:00.000Z" },
  "source": "manual",
  "isEstimated": false,
  "validationStatus": "validated",
  "deviceId": null,
  "batchId": null,
  "notes": "À jeun",
  "createdAt": { "$date": "2026-12-24T08:00:05.000Z" },
  "updatedAt": { "$date": "2026-12-24T08:00:05.000Z" }
}
```

### `fitness_goals`
```json
{
  "id": "1a2b3c4d5e6f4a7b8c9d0e1f2a3b4c5d",
  "userId": "u_abc123",
  "type": "weight_loss",
  "title": "Perdre 5 kg",
  "description": "Objectif été",
  "startDate": "2026-12-24",
  "targetDate": "2027-03-24",
  "startValue": 78.5,
  "currentValue": 78.5,
  "targetValue": 73.5,
  "unit": "kg",
  "status": "active",
  "progressPercent": 0,
  "progressHistory": [],
  "evaluation": {
    "feasible": true, "realistic": true,
    "weeklyRate": 0.38, "weeklyRateUnit": "% du poids/semaine",
    "weeksRemaining": 13, "durationWeeks": 13,
    "message": "Objectif sur 13 semaines : ...",
    "warnings": []
  },
  "completedAt": null,
  "createdAt": { "$date": "2026-12-24T09:10:00.000Z" },
  "updatedAt": { "$date": "2026-12-24T09:10:00.000Z" }
}
```

### `athlete_activity_history` (projection de séance)
```json
{
  "userId": "u_abc123",
  "activityType": "strength",
  "source": "session_sync",
  "sourceId": "session_0042",
  "performedAt": { "$date": "2026-12-23T18:15:00.000Z" },
  "durationMinutes": 52.0,
  "caloriesBurned": 340.0,
  "intensity": "moderate",
  "muscleGroups": [],
  "createdAt": { "$date": "2026-12-24T09:20:00.000Z" }
}
```

### `athlete_assessments`
```json
{
  "id": "aa11bb22cc33dd44ee55ff6677889900",
  "userId": "u_abc123",
  "level": "intermediate",
  "levelLabel": "Intermédiaire",
  "computedLevel": "intermediate",
  "score": 61.5,
  "dimensions": {
    "experience": 60.0, "frequency": 75.0, "consistency": 80.0,
    "volume": 52.0, "goalAlignment": 90.0, "capabilities": 40.0
  },
  "programTier": "progression",
  "volumeGuidance": { "weeklySessions": 4, "sessionMinutes": 50, "intensity": "moderate" },
  "explanation": ["Niveau déclaré : Intermédiaire.", "3 séance(s) enregistrée(s) sur les 30 derniers jours.", "..."],
  "inputs": {
    "declaredLevel": "intermediate", "experienceYears": 4.0,
    "sessions30d": 3, "sessions90d": 9,
    "weeksTracked30d": 5, "activeWeeks30d": 4,
    "regularityPercent30d": 80.0, "sessionsPerWeek30d": 2.6,
    "targetDaysPerWeek": 4, "activeGoalsCount": 2
  },
  "engine": "rule-based-v1",
  "isDeterministic": true,
  "previousLevel": null,
  "assessedAt": { "$date": "2026-12-24T09:25:00.000Z" }
}
```

## 9. Intégrité, sauvegarde et exploitation

- **Aucune migration destructive** : les collections Phase 3 sont indépendantes ; leur suppression
  éventuelle n'affecterait pas les collections existantes (mais ferait perdre les données de
  santé des athlètes). Toute opération de maintenance doit être précédée d'une sauvegarde
  (`mongodump` de la base `sport_energy` ou export Atlas) et validée par le propriétaire.
- **Aucune écriture sur les collections existantes par la Phase 3** (lecture seule de `users`,
  `sessions` ; les écritures se limitent aux 5 collections ci-dessus).
- **Vérifications en lecture** (utiles après un test) :
  ```javascript
  db.athlete_profiles.countDocuments({})
  db.body_measurements.countDocuments({})
  db.fitness_goals.countDocuments({})
  db.athlete_activity_history.countDocuments({})
  db.athlete_assessments.countDocuments({})
  ```
- **Journalisation** : aucun jeton, mot de passe ou secret n'est journalisé ; les erreurs
  internes sont loguées sans exposer les données utilisateur.
- **Évolution de schéma** : `athlete_profiles.schemaVersion = 1` permet de futures migrations
  additives et documentées.
