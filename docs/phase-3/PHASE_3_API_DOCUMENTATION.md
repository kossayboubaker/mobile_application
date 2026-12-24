# PHASE 3 — Documentation API (FastAPI)

**Base URL (développement)** : `http://<IP_PC>:8000/api`
**OpenAPI** : `/docs` (Swagger UI) et `/openapi.json` générés par FastAPI
**Authentification** : `Authorization: Bearer <accessToken>` (JWT) obligatoire sur **tous** les
endpoints Phase 3 — obtenu via `POST /api/auth/login` (existant, inchangé).
**Collections** : voir `PHASE_3_MONGODB_SCHEMA.md`. **Modèle détaillé** : `PHASE_3_DATA_MODEL.md`.

> ⚠️ Les chemins exposés sont `/api/athlete/...` (préfixe `/api` ajouté dans `backend/app/main.py`).
> Côté Flutter, `MongoApiService` ajoute déjà `/api`, les chemins du service sont donc `/athlete/...`.

## 1. Conventions générales

### 1.1 Format des réponses
- **Succès** : objet JSON direct (pas d'enveloppe `ok`), ex. `{"profile": {...}}`, `{"items": [...], "total": 3, "limit": 50, "offset": 0}`.
- **Erreur** : `{"error": "Message en français."}` avec code HTTP adapté :
  - `400` : validation / données invalides (bornes, type, date, plage, etc.)
  - `401` : jeton absent, invalide ou expiré
  - `403` : accès refusé (données privées d'un autre athlète)
  - `404` : ressource introuvable ou n'appartenant pas à l'utilisateur
  - `500` : erreur interne (aucun détail technique exposé)
- Les dates calendaires pures sont `YYYY-MM-DD` ; les horodatages sont ISO 8601 UTC
  (`2026-12-24T10:15:30.000Z`).
- Les utilisateurs sont identifiés par `idUtilisateur` (claim du JWT). Le serveur **force**
  `userId` à partir du jeton : aucun `userId` n'est accepté dans le corps de requête.
- Tous les champs numériques refusent `NaN`/`Infinity` (`allow_inf_nan=False`).
- Corps JSON limité à 8 Mio (`MAX_BODY_BYTES`).

### 1.2 Ownership et RBAC
- **Athlète** : lecture/écriture de ses propres données uniquement.
- **Admin** : lecture possible du profil d'un athlète via `GET /athlete/profiles/{userId}` ;
  ne peut pas écrire à la place de l'athlète.
- **Coach** : lecture du profil d'un athlète **uniquement si** `shareWithCoach: true` dans le
  profil de l'athlète (profil seul ; aucune mesure détaillée, aucun objectif).
- Toute autre tentative de lecture d'un autre utilisateur retourne `403`
  (« Accès refusé : les données physiques sont privées. »).

### 1.3 Pagination
- Paramètres `limit` (plafonné) et `offset` (≥ 0) ; réponse `{items, total, limit, offset}`.
- Valeurs par défaut / plafonds : mesures `limit` 50 / 200 ; objectifs 50 / 200 ;
  historique classification 20 / 100 ; séries de mesures `limit` 1000 / 5000 ; activité (voir § 6).

### 1.4 Plages temporelles
`range` accepte `7d`, `30d`, `3m`, `6m`, `1y`, `all` (défaut `30d`). Toute autre valeur → `400`
« Plage invalide (7d, 30d, 3m, 6m, 1y, all). ».

## 2. Étape 1 — Smart Athlete Profile

### `GET /api/athlete/profile`
Retourne le profil de l'utilisateur courant. Si aucun document n'existe : profil vide
(`completed: false`, valeurs par défaut, `userId` du jeton) — jamais de `404`.

**Réponse 200**
```json
{
  "profile": {
    "userId": "<idUtilisateur>",
    "nom": "Phone", "prenom": "Test",
    "birthDate": "1998-05-12",
    "age": 28,
    "gender": "male",
    "heightCm": 178.0,
    "currentWeightKg": 78.5,
    "bmi": 24.8,
    "bmiCategory": { "label": "...", "interpretation": "...", "limits": ["..."] },
    "sportLevel": "intermediate",
    "experienceYears": 4,
    "sportsPracticed": ["running", "strength"],
    "personalGoals": ["weight_loss", "endurance"],
    "weeklyAvailability": { "daysPerWeek": 4, "minutesPerSession": 60, "preferredDays": ["mon", "wed", "fri", "sat"] },
    "trainingPreferences": ["gym", "cardio"],
    "availableEquipment": ["dumbbells", "machines"],
    "dietaryPreferences": ["balanced"],
    "restrictions": [],
    "declaredInjuries": [{ "zone": "genou gauche", "description": "gêne ancienne", "since": "2024" }],
    "shareWithCoach": false,
    "privacy": { "visibility": "private" },
    "profileCompleteness": 85,
    "completed": true,
    "schemaVersion": 1,
    "createdAt": "2026-12-24T09:00:00.000Z",
    "updatedAt": "2026-12-24T09:30:00.000Z"
  }
}
```

### `PUT /api/athlete/profile`
Création/remplacement complet validé. Corps = champs éditables du profil (tous optionnels à la
validation, mais les champs fournis sont contrôlés) :

| Champ | Règles |
|---|---|
| `nom`, `prenom` | 1–80 car., trim ; à défaut repris de `users` |
| `birthDate` | `YYYY-MM-DD`, date valide, pas dans le futur, âge 5–120 ans |
| `gender` | `male`, `female`, `other`, `prefer_not_to_say` |
| `heightCm` | 50–280 |
| `currentWeightKg` | 2–650 |
| `sportLevel` | `beginner`, `amateur`, `intermediate`, `advanced`, `professional` |
| `experienceYears` | 0–70 |
| `sportsPracticed` | string[] (1–60 car. chacun) |
| `personalGoals` | sous-ensemble des 7 types d'objectifs |
| `weeklyAvailability` | `{daysPerWeek: 0–7, minutesPerSession: 10–300, preferredDays: [mon..sun]}` |
| `trainingPreferences`, `availableEquipment`, `dietaryPreferences` | string[] |
| `restrictions` | string[] (≤ 120 car.) |
| `declaredInjuries` | `[{zone (1–60), description? ≤200, since? ≤40}]` |
| `shareWithCoach` | bool, défaut `false` |

**Réponse 200** : `{"profile": {...}}` (avec champs calculés à jour).
**`PATCH /api/athlete/profile`** : mise à jour partielle ; seuls les champs fournis sont
remplacés, les listes envoyées `null` deviennent `[]`, `nom`/`prenom` conservés s'ils sont vides.

### `GET /api/athlete/profiles/{targetUserId}`
- Soi-même → même résultat que `GET /athlete/profile`.
- Admin → profil de la cible ; `404` si introuvable (« Profil athlète introuvable. »).
- Coach + `shareWithCoach: true` → profil avec `sharedWithCoach: true`.
- Sinon → `403` « Accès refusé : les données physiques sont privées. ».

## 3. Étape 2 — Body Progress Tracking

Types et unités imposées / bornes :

| `type` | Unité | Bornes |
|---|---|---|
| `weight` | `kg` | 2–650 |
| `height` | `cm` | 50–280 |
| `waist` | `cm` | 30–250 |
| `chest` | `cm` | 40–250 |
| `arms` | `cm` | 10–100 |
| `thighs` | `cm` | 15–150 |
| `body_fat_percent` | `%` | 2–75 |
| `muscle_mass` | `kg` | 5–200 |
| `bmi` | `kg/m2` | 8–80 — **jamais saisi**, calculé serveur |

`source` : `manual` (défaut), `manual_correction`, `camera_estimate_confirmed`,
`camera_estimate`, `connected_device`. `isEstimated` est vrai uniquement pour
`camera_estimate` ; `validationStatus` : `validated` (défaut), `pending` (défaut pour
`camera_estimate`), `rejected` — une estimation caméra non confirmée ne peut pas être marquée
`validated` (`400`).

### `POST /api/athlete/measurements` — **201**
Corps :
```json
{
  "type": "weight",
  "value": 78.2,
  "unit": "kg",
  "measuredDate": "2026-12-24",
  "measuredAt": "2026-12-24T08:00:00Z",
  "source": "manual",
  "validationStatus": "validated",
  "deviceId": null,
  "notes": "À jeun"
}
```
- `type` obligatoire ; `value` obligatoire (bornes ci-dessus, `NaN`/`Inf` refusés).
- `unit` optionnelle : si fournie et différente de l'unité imposée → `400`.
- `measuredDate` par défaut aujourd'hui (pas dans le futur) ; `measuredAt` par défaut
  l'horodatage courant cohérent avec la date.
- `validationStatus` optionnel (voir § 3) ; `source` par défaut `manual`.
- Réponse : `{"measurement": {...}}` ; si `type` = `weight`/`height`, le profil est synchronisé
  (`currentWeightKg` / `heightCm`).

### `POST /api/athlete/measurements/batch` — **201**
Corps :
```json
{
  "measuredDate": "2026-12-24",
  "source": "manual",
  "notes": "",
  "values": {
    "weightKg": 78.2, "heightCm": 178,
    "waistCm": 84, "chestCm": 102, "armsCm": 35, "thighsCm": 56,
    "bodyFatPercent": 17.5, "muscleMassKg": 60.5
  }
}
```
- Au moins une valeur requise. Chaque valeur est validée (bornes/type), enregistrée avec le même
  `batchId`.
- Si le lot contient `weightKg` ou `heightCm`, un document `bmi` est créé à partir du dernier
  poids/taille connus (mesures puis profil), **estimé** (`isEstimated: true`, même `source` et
  même `batchId`, statut `pending` si la source est `pending`, sinon `validated`) et jamais saisi
  par l'utilisateur.
- Réponse : `{"batchId": "...", "measurements": [...], "bmi": {...} | null}`.

### `GET /api/athlete/measurements`
Filtres : `type`, `from` (`YYYY-MM-DD`), `to` (`YYYY-MM-DD`), `limit` (défaut 50, max 200),
`offset`. Tri `measuredAt` décroissant.
Réponse : `{"items": [measurement], "total": 12, "limit": 50, "offset": 0}`.
Un `measurement` : `{id, userId, type, value, unit, measuredDate, measuredAt, source, isEstimated,
validationStatus, deviceId, batchId, notes, createdAt, updatedAt}`.

### `GET /api/athlete/measurements/latest`
Dernière mesure par type + IMC + interprétation.
```json
{
  "items": { "weight": {...}, "height": {...}, "waist": {...}, "...": "..." },
  "bmi": { "value": 24.8, "category": "...", "interpretation": "...", "limits": ["..."] },
  "hasData": true
}
```
`bmi` vaut `null` si poids ou taille inconnus. Interprétation **adulte uniquement** : < 18,5
sous-poids ; 18,5–24,9 normal ; 25–29,9 surpoids ; ≥ 30 obésité ; non applicable < 18 ans,
grossesse, athlètes très musclés (limites toujours renvoyées).

### `GET /api/athlete/measurements/series`
Query : `type` (défaut `weight`), `range` (`7d|30d|3m|6m|1y|all`, défaut `30d`),
`limit` (défaut 1000, max 5000). Points triés chronologiquement.
```json
{
  "type": "weight", "unit": "kg", "range": "30d",
  "from": "2026-11-25", "to": "2026-12-24",
  "points": [
    { "id": "...", "date": "2026-12-01", "measuredAt": "...", "value": 78.2, "unit": "kg",
      "source": "manual", "isEstimated": false, "validationStatus": "validated" }
  ]
}
```

### `DELETE /api/athlete/measurements/{id}`
Supprime uniquement une mesure appartenant à l'utilisateur (`404` sinon). Réponse :
`{"ok": true}`.

## 4. Étape 3 — Smart Goal Engine

7 types : `weight_loss`, `muscle_gain`, `fat_loss`, `strength`, `endurance`,
`fitness_maintenance`, `general_wellness`.
Statuts stockés : `active`, `achieved`, `paused`, `cancelled` ; statut **effectif** calculé :
`expired` si `active` et `targetDate` dépassée (champ `expired: true`, sans écriture).

### `GET /api/athlete/goals`
Query : `status` (`active|achieved|paused|cancelled|expired`), `limit` (50/200), `offset`.
- `status=active` → objectifs actifs non expirés ;
- `status=expired` → actifs dont `targetDate < aujourd'hui` ;
- sans filtre → tous.
Tri `targetDate` croissant puis `createdAt` décroissant.
Réponse : `{"items": [goal], "total": n, "limit": 50, "offset": 0}`.

Un `goal` : `{id, userId, type, typeLabel, title, description, startDate, targetDate,
startValue, currentValue, targetValue, unit, status, effectiveStatus, expired, progressPercent,
progressHistory, evaluation, completedAt, createdAt, updatedAt}`.

### `POST /api/athlete/goals` — **201**
```json
{
  "type": "weight_loss",
  "title": "Perdre 5 kg",
  "description": "Objectif été",
  "startDate": "2026-12-24",
  "targetDate": "2027-03-24",
  "startValue": 78.5,
  "targetValue": 73.5,
  "unit": "kg"
}
```
- `type` et `title` (1–100) et `targetDate` (> `startDate`, `startDate` par défaut aujourd'hui)
  obligatoires.
- Pour `weight_loss`/`fat_loss` : `targetValue < startValue` ; pour `muscle_gain` :
  `targetValue > startValue`. Unité `kg` imposée pour les objectifs de poids (déduite si absente).
- Évaluation déterministe retournée dans `evaluation` :
  `{feasible, realistic, weeklyRate, weeklyRateUnit, weeksRemaining, durationWeeks, message, warnings[]}`.
  - Perte : rythme réaliste 0,25–1,0 % du poids/semaine ; prise de muscle : 0,1–0,5 kg/semaine.
  - Avertissements si rythme hors plage, durée < 2 semaines ou > 104 semaines.
  - Objectifs sans cible numérique : réaliste si durée ≥ 2 semaines et ≤ 2 ans.
- `currentValue` initialisé à `startValue`, `progressPercent` = 0, `progressHistory` = `[]`.

### `GET /api/athlete/goals/{id}`
Réponse : `{"goal": {...}}` ; `404` « Objectif introuvable. » si inconnu ou appartenant à un autre.

### `PATCH /api/athlete/goals/{id}`
Champs modifiables : `title`, `description`, `targetDate`, `startValue`, `targetValue`, `unit`,
`status` (`active|paused|cancelled`). `type` et `startDate` ne sont pas modifiables.
Les règles de dates/direction/unité sont revalidées et `evaluation` est recalculée.
Réponse : `{"goal": {...}}`.

### `POST /api/athlete/goals/{id}/progress`
Corps : `{ "value": 76.0, "date": "2026-12-31", "note": "..." }` **ou**
`{ "percent": 40, "date": "2026-12-31", "note": "..." }` (au moins `value` ou `percent`).
- Avec `startValue`/`targetValue` : `percent = (value - start)/(target - start) × 100`,
  borné 0–100 (inversion gérée).
- Sinon : `percent` fourni (0–100).
- Ajout d'une entrée `{date, value, percent, note, recordedAt}` dans `progressHistory` ;
  passage automatique à `achieved` (et `completedAt` renseigné) si `percent ≥ 100`.
- Réponse : `{"goal": {...}}`.

### `POST /api/athlete/goals/{id}/cancel`
Annulation douce : passe `status` à `cancelled` (le document est conservé).
Réponse : `{"goal": {...}}`.

## 5. Étape 4 — Activité et classification athlète

Type d'activité : `workout`, `cardio`, `strength`, `mobility`, `walk`, `run`, `cycle`, `other`.
Intensité : `light`, `moderate`, `vigorous`. Source : `manual`, `session_sync`, `program`.

### `GET /api/athlete/activity`
Query : `from`/`to` (`YYYY-MM-DD`, optionnels), `limit` (défaut 50, max 200), `offset`.
Tri `performedAt` décroissant. Réponse :
`{"items": [activity], "total": n, "limit": ..., "offset": ...}`.
Une `activity` : `{id, userId, activityType, source, sourceId, performedAt, durationMinutes,
caloriesBurned, intensity, muscleGroups, notes, createdAt}`.

### `POST /api/athlete/activity` — **201**
```json
{
  "activityType": "run",
  "performedAt": "2026-12-24T07:30:00Z",
  "durationMinutes": 42,
  "caloriesBurned": 380,
  "intensity": "moderate",
  "muscleGroups": ["jambes"],
  "notes": "Footing matin"
}
```
`durationMinutes` 0–600 (défaut 0), `caloriesBurned` 0–10000 optionnel, `performedAt` par défaut
maintenant. Réponse : `{"activity": {...}}`.

### `GET /api/athlete/activity/summary?range=30d`
Les séances terminées existantes (`sessions`) sont projetées de façon **idempotente** dans
`athlete_activity_history` (`source: session_sync`, clé `sourceId`), sans modifier `sessions`.
```json
{
  "range": "30d", "from": "2026-11-25", "to": "2026-12-24",
  "totals": { "sessionsCount": 12, "totalMinutes": 520.0, "totalCalories": 4100.0, "activeDays": 10 },
  "weekly": [ { "weekStart": "2026-11-23", "sessions": 3, "minutes": 130.0, "calories": 1000.0 } ],
  "monthly": [ { "month": "2026-12", "sessions": 8, "minutes": 350.0, "calories": 2700.0 } ],
  "byType": [ { "type": "run", "count": 6, "minutes": 250.0, "calories": 2100.0 } ],
  "calendar": [ { "date": "2026-12-01", "sessions": 1, "minutes": 45.0, "level": 3 } ],
  "regularity": {
    "weeksTracked": 5, "activeWeeks": 4, "regularityPercent": 80.0,
    "currentStreakWeeks": 2, "sessionsPerWeekAvg": 2.4
  }
}
```
Niveau de calendrier : `level` 1 (≤ 15 min), 2 (≤ 30), 3 (≤ 60), 4 (> 60).

### `POST /api/athlete/classification/evaluate` — **201**
Calcule une évaluation déterministe (`rule-based-v1`) sur les données réelles (profil,
activité 28/90 j, objectifs actifs) et l'archive dans `athlete_assessments` sans écraser
l'historique. Réponse : `{"assessment": {...}}`.

Un `assessment` : `{id, userId, level, levelLabel, computedLevel, score, dimensions, programTier,
volumeGuidance, explanation, inputs, engine, isDeterministic, previousLevel, assessedAt,
persisted}` (avec `id: null` et `persisted: false` lorsque l'évaluation est calculée à la volée
sans archivage).

- `level` / `computedLevel` : `beginner`, `amateur`, `intermediate`, `advanced`, `professional`.
- `dimensions` (0–100) : `experience` (20 %), `frequency` (25 %), `consistency` (20 %),
  `volume` (15 %), `goalAlignment` (10 %), `capabilities` (10 %).
- `programTier` : `discovery`, `foundation`, `progression`, `performance`, `elite`.
- `volumeGuidance` : `{weeklySessions, sessionMinutes, intensity}` — repères indicatifs.
- `explanation` : facteurs lisibles en français ; `previousLevel` : niveau précédent ou `null`.
- Plancher : le niveau déclaré (`sportLevel`) peut maintenir un plancher tant que l'historique
  ne le dépasse pas (mentionné dans `explanation`).

### `GET /api/athlete/classification/current`
Dernière évaluation archivée, ou calcul à la volée (non archivé) s'il n'en existe aucune.
Réponse : `{"assessment": {...}}`.

### `GET /api/athlete/classification/history`
Query : `limit` (défaut 20, max 100), `offset`. Tri `assessedAt` décroissant.
Réponse : `{"items": [assessment], "total": n, "limit": 20, "offset": 0}`.

## 6. Étape 7 — Interfaces IA futures

### `GET /api/athlete/ai/capabilities`
Authentifié. Retourne le catalogue **honnête** des services IA futurs (aucun n'est intégré) :
```json
{
  "services": [
    {
      "service": "ai_fitness_recommendation",
      "label": "Recommandation sportive IA",
      "description": "Séances et charges personnalisées à partir du profil, des objectifs et de l'historique.",
      "status": "not_integrated",
      "integrated": false,
      "model": null,
      "requiredData": ["athlete_profiles (...)", "fitness_goals (...)", "..."],
      "expectedOutputs": ["programme hebdomadaire structuré", "..."],
      "evaluationData": ["jeux de profils simulés et réels anonymisés", "..."]
    }
  ],
  "disclaimer": "Aucun modèle d'intelligence artificielle n'est intégré en Phase 3 : aucune recommandation ni estimation simulée n'est produite."
}
```
Services exposés : `ai_fitness_recommendation`, `ai_nutrition_recommendation`,
`computer_vision_assessment`, `predictive_ml`, `ai_coach`.
`run()` sur chaque interface lève `ServiceNotIntegratedError` : aucune réponse inventée,
aucune écriture.

## 7. Tableau récapitulatif des endpoints

| Méthode | Chemin | Auth | Succès | Rôle / portée |
|---|---|---|---|---|
| GET | `/api/athlete/profile` | JWT | 200 | soi |
| PUT | `/api/athlete/profile` | JWT | 200 | soi |
| PATCH | `/api/athlete/profile` | JWT | 200 | soi |
| GET | `/api/athlete/profiles/{targetUserId}` | JWT | 200 | Admin, Coach si partagé |
| POST | `/api/athlete/measurements` | JWT | 201 | soi |
| POST | `/api/athlete/measurements/batch` | JWT | 201 | soi |
| GET | `/api/athlete/measurements` | JWT | 200 | soi |
| GET | `/api/athlete/measurements/latest` | JWT | 200 | soi |
| GET | `/api/athlete/measurements/series` | JWT | 200 | soi |
| DELETE | `/api/athlete/measurements/{id}` | JWT | 200 | propriétaire |
| GET | `/api/athlete/goals` | JWT | 200 | soi |
| POST | `/api/athlete/goals` | JWT | 201 | soi |
| GET | `/api/athlete/goals/{id}` | JWT | 200 | soi |
| PATCH | `/api/athlete/goals/{id}` | JWT | 200 | soi |
| POST | `/api/athlete/goals/{id}/progress` | JWT | 200 | soi |
| POST | `/api/athlete/goals/{id}/cancel` | JWT | 200 | soi |
| GET | `/api/athlete/activity` | JWT | 200 | soi |
| POST | `/api/athlete/activity` | JWT | 201 | soi |
| GET | `/api/athlete/activity/summary` | JWT | 200 | soi |
| POST | `/api/athlete/classification/evaluate` | JWT | 201 | soi |
| GET | `/api/athlete/classification/current` | JWT | 200 | soi |
| GET | `/api/athlete/classification/history` | JWT | 200 | soi |
| GET | `/api/athlete/ai/capabilities` | JWT | 200 | tout utilisateur authentifié |

## 8. Exemple d'appel (curl)

```bash
# Connexion (endpoint existant)
curl -s -X POST http://192.168.1.116:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test.phone@sportenergy.tn","password":"************"}'

# Lecture du profil sportif
curl -s http://192.168.1.116:8000/api/athlete/profile \
  -H "Authorization: Bearer <ACCESS_TOKEN>"
```

> Les mots de passe et jetons réels ne doivent jamais être consignés dans les rapports ou les logs.
