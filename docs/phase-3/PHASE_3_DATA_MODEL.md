# PHASE 3 — Modèle de données MongoDB

**Base** : `sport_energy` (MongoDB Atlas) — **collections nouvelles et additives uniquement**.
Aucune collection existante n'est supprimée ni restructurée. Lien avec l'existant :
`athlete_profiles.userId`, `body_measurements.userId`, `fitness_goals.userId`,
`athlete_activity_history.userId`, `athlete_assessments.userId` référencent
`users.idUtilisateur`. La collection existante `users` n'est **pas** modifiée par la Phase 3.

## 1. Principes

- **Ownership strict** : chaque document porte `userId`. Toute lecture/écriture vérifie
  `userId == utilisateur authentifié (idUtilisateur du JWT)` ; exception lecture : rôle Admin
  (jamais écriture à la place de l'athlète) et Coach **uniquement si** `shareWithCoach: true`
  (autorisation explicite de l'athlète, profil seul, pas les mesures détaillées).
- **Données physiques privées par défaut** : `privacy.visibility = "private"`.
- **Unités explicites** : chaque mesure porte `value` + `unit`.
- **Distinction mesure / estimation** : `source` + `validationStatus` + `isEstimated`.
- **Dates ISO 8601 UTC** (`iso_js` / `datetime` UTC) ; les dates calendaires pures
  (`birthDate`, `startDate`, `targetDate`, `measuredDate`) sont stockées `YYYY-MM-DD`.
- **Validations Pydantic** côté FastAPI et contrôles métier côté service.
- **Pas de suppression destructive** : objectifs annulés/archivés via `status`, mesures
  supprimables par leur propriétaire uniquement (`DELETE` de son propre document).

## 2. Collection `athlete_profiles`

Un document par athlète, clé métier `userId` (unique).

| Champ | Type | Règles |
|---|---|---|
| `userId` | string | `idUtilisateur` du jeton ; unique ; immuable |
| `nom`, `prenom` | string | 1–80 caractères, trim |
| `birthDate` | string `YYYY-MM-DD` | date valide, pas dans le futur, âge 5–120 ans |
| `gender` | enum | `male`, `female`, `other`, `prefer_not_to_say` |
| `heightCm` | number | 50–280 |
| `currentWeightKg` | number | 2–650 |
| `sportLevel` | enum | `beginner`, `amateur`, `intermediate`, `advanced`, `professional` |
| `experienceYears` | number | 0–70 |
| `sportsPracticed` | string[] | max 10 éléments, 1–60 car. |
| `personalGoals` | string[] | types d'objectifs déclarés (sous-ensemble des 7 types du moteur) |
| `weeklyAvailability` | objet | `daysPerWeek` 0–7, `minutesPerSession` 10–300, `preferredDays` string[] (`mon`…`sun`) |
| `trainingPreferences` | string[] | ex. `home`, `gym`, `outdoor`, `bodyweight`, `cardio`, `strength`, `hiit`, `mobility` |
| `availableEquipment` | string[] | ex. `none`, `dumbbells`, `barbell`, `kettlebell`, `resistance_bands`, `machines`, `cardio_machine` |
| `dietaryPreferences` | string[] | ex. `balanced`, `vegetarian`, `vegan`, `halal`, `low_carb`, `high_protein`, `mediterranean` |
| `restrictions` | string[] | restrictions alimentaires / médicales déclarées, max 20 × 120 car. |
| `declaredInjuries` | objet[] | `{zone, description?, since?}` — zone 1–60 car., description ≤ 200 car. |
| `shareWithCoach` | bool | défaut `false` — autorisation explicite de partage du profil (pas des mesures) |
| `privacy` | objet | `visibility: "private"` uniquement en Phase 3 |
| `profileCompleteness` | number 0–100 | calculé serveur (champs clés renseignés) |
| `schemaVersion` | int | `1` |
| `createdAt`, `updatedAt` | datetime UTC | serveur |

**Champs calculés (non stockés ou recalculés)** : `age` (années révolues à partir de `birthDate`),
`bmi` (`poids / (taille/100)²`, 1 décimale) et `bmiCategory` avec limites d'interprétation.

**Index** : `{userId: 1}` unique ; `{updatedAt: -1}`.

## 3. Collection `body_measurements`

Un document par mesure élémentaire (une valeur, une unité, une date).

| Champ | Type | Règles |
|---|---|---|
| `id` | string UUID | identifiant serveur |
| `userId` | string | propriétaire (`idUtilisateur`) |
| `type` | enum | `weight`, `height`, `bmi`, `waist`, `chest`, `arms`, `thighs`, `body_fat_percent`, `muscle_mass` |
| `value` | number | bornes par type (voir § 3.1) |
| `unit` | enum | `kg`, `cm`, `%`, `kg/m2` — imposée par le type |
| `measuredDate` | string `YYYY-MM-DD` | date de la mesure (pas dans le futur) |
| `measuredAt` | datetime UTC | horodatage complet (tri) |
| `source` | enum | `manual`, `manual_correction`, `camera_estimate_confirmed`, `camera_estimate`, `connected_device` |
| `isEstimated` | bool | `true` pour `camera_estimate` ; jamais présenté comme mesure réelle |
| `validationStatus` | enum | `validated`, `pending`, `rejected` — `pending` si estimation non confirmée |
| `deviceId` | string? | prévu pour appareils connectés (ex. balance) |
| `batchId` | string? | regroupe les mesures saisies ensemble |
| `notes` | string? | ≤ 200 car. |
| `createdAt`, `updatedAt` | datetime UTC | serveur |

### 3.1 Bornes et unités par type

| Type | Unité | Bornes |
|---|---|---|
| `weight` | `kg` | 2–650 |
| `height` | `cm` | 50–280 |
| `bmi` | `kg/m2` | 8–80 (calculé serveur lors d'une saisie poids + taille) |
| `waist` | `cm` | 30–250 |
| `chest` | `cm` | 40–250 |
| `arms` | `cm` | 10–100 |
| `thighs` | `cm` | 15–150 |
| `body_fat_percent` | `%` | 2–75 |
| `muscle_mass` | `kg` | 5–200 |

**Règles** :
- `bmi` n'est jamais saisi directement : il est calculé à partir du poids et de la taille
  (dernières valeurs connues : mesures puis profil). L'IMC est une **estimation**, marqué
  `isEstimated: true` et accompagné de limites d'interprétation (adulte uniquement : < 18,5
  sous-poids ; 18,5–24,9 normal ; 25–29,9 surpoids ; ≥ 30 obésité ; non applicable < 18 ans,
  grossesse, athlètes très musclés).
- `POST /api/athlete/measurements` accepte une mesure simple ; `POST /api/athlete/measurements/batch`
  accepte un relevé multi-mesures (poids, taille, tours, composition) et crée le lot avec un même
  `batchId`, plus éventuellement le BMI calculé.
- La dernière mesure `weight` met à jour `athlete_profiles.currentWeightKg` (si profil existant) et
  la dernière `height` met à jour `athlete_profiles.heightCm` — cohérence sans double saisie.

**Index** : `{userId: 1, type: 1, measuredAt: -1}` ; `{userId: 1, measuredAt: -1}` ; `{id: 1}` unique ;
`{batchId: 1}`.

## 4. Collection `fitness_goals`

| Champ | Type | Règles |
|---|---|---|
| `id` | string UUID | identifiant serveur |
| `userId` | string | propriétaire |
| `type` | enum | `weight_loss`, `muscle_gain`, `fat_loss`, `strength`, `endurance`, `fitness_maintenance`, `general_wellness` |
| `title` | string | 1–100 car. |
| `description` | string? | ≤ 500 car. |
| `startDate` | string `YYYY-MM-DD` | défaut aujourd'hui |
| `targetDate` | string `YYYY-MM-DD` | > `startDate` |
| `startValue` | number? | ex. poids de départ (kg) |
| `currentValue` | number? | dernière valeur saisie |
| `targetValue` | number? | cible (ex. 75 kg) |
| `unit` | string? | `kg`, `cm`, `min`, `reps`, `%`, `sessions`… |
| `status` | enum | `active`, `achieved`, `paused`, `cancelled`, `expired` |
| `progressPercent` | number 0–100 | calculé (dernière évaluation ou 0) |
| `progressHistory` | objet[] | `{date, value, percent, note?, recordedAt}` — ajout via endpoint dédié |
| `evaluation` | objet | `{feasible, realistic, weeklyRate, weeksRemaining, message, warnings[]}` calculé création/mise à jour |
| `completedAt` | datetime? | quand atteint |
| `createdAt`, `updatedAt` | datetime UTC | serveur |

**Évaluation déterministe (pas d'IA)** :
- `weight_loss` / `fat_loss` : rythme hebdomadaire = delta / semaines ; rythme réaliste
  0,25–1,0 % du poids par semaine ; avertissement si hors plage, si durée < 2 semaines ou > 104 semaines.
- `muscle_gain` : 0,1–0,5 kg/semaine conseillé ; même logique d'avertissement.
- Objectifs sans cible numérique (`strength`, `endurance`, `fitness_maintenance`, `general_wellness`) :
  progression via `progressHistory` (pourcentage ou valeur) ; réaliste si durée ≥ 2 semaines et ≤ 2 ans.
- Progression : si `startValue`/`targetValue` fournis, `percent = (current - start)/(target - start)*100`
  borné 0–100 (inversion gérée si cible < départ) ; sinon `percent` fourni par l'utilisateur (0–100).
- Statut `achieved` automatique si `percent >= 100` lors de l'enregistrement d'une progression ;
  `expired` proposé par `GET` si `targetDate` dépassée et non atteint (calcul, non destructif).

**Index** : `{userId: 1, status: 1, targetDate: 1}` ; `{id: 1}` unique.

## 5. Collection `athlete_activity_history`

Événements d'activité normalisés pour les statistiques et la classification. **Ne remplace pas
`sessions`** : les séances terminées y sont projetées (idempotent via `sourceId`) à la demande ou à
la lecture. Écritures additives uniquement.

| Champ | Type | Règles |
|---|---|---|
| `id` | string UUID | identifiant |
| `userId` | string | propriétaire |
| `activityType` | enum | `workout`, `cardio`, `strength`, `mobility`, `walk`, `run`, `cycle`, `other` |
| `source` | enum | `session_sync`, `manual`, `program` |
| `sourceId` | string? | id de séance (`sessions.id`) pour idempotence |
| `performedAt` | datetime UTC | date/heure de l'activité |
| `durationMinutes` | number | 0–600 |
| `caloriesBurned` | number? | ≥ 0 |
| `intensity` | enum? | `light`, `moderate`, `vigorous` |
| `muscleGroups` | string[]? | groupes sollicités si fournis |
| `createdAt` | datetime UTC | serveur |

**Index** : `{userId: 1, performedAt: -1}` ; `{userId: 1, source: 1, sourceId: 1}` unique partiel
(`sourceId` string).

## 6. Collection `athlete_assessments`

Historique des classifications (jamais écrasé : une nouvelle évaluation crée un document).

| Champ | Type | Règles |
|---|---|---|
| `id` | string UUID | identifiant |
| `userId` | string | propriétaire |
| `level` | enum | `beginner`, `amateur`, `intermediate`, `advanced`, `professional` |
| `score` | number 0–100 | score composite |
| `dimensions` | objet | `experience`, `frequency`, `consistency`, `capabilities`, `goalAlignment`, `adherence` (0–100) |
| `programTier` | string | `discovery`, `foundation`, `progression`, `performance`, `elite` |
| `volumeGuidance` | objet | `weeklySessions`, `sessionMinutes`, `intensity` — repères indicatifs |
| `explanation` | string[] | facteurs ayant contribué (lisible) |
| `inputs` | objet | instantané résumé (années d'expérience, séances 28 j, régularité %, niveau déclaré, objectifs actifs) |
| `engine` | string | `rule-based-v1` |
| `isDeterministic` | bool | `true` |
| `previousLevel` | string? | niveau de l'évaluation précédente |
| `assessedAt` | datetime UTC | serveur |

**Index** : `{userId: 1, assessedAt: -1}`.

**Moteur (règles déterministes, évolutif)** :
- Expérience déclarée (`experienceYears`, `sportLevel`) : 20 pts.
- Fréquence (séances/semaine sur 28 j, comparée à la disponibilité) : 25 pts.
- Régularité (semaines actives / semaines écoulées sur 28 j) : 20 pts.
- Historique / volume (séances 90 j + durée moyenne) : 15 pts.
- Objectifs actifs et alignement : 10 pts.
- Capacités déclarées (équipement, sports pratiqués) : 10 pts.
- Seuils : < 25 `beginner`, < 45 `amateur`, < 65 `intermediate`, < 85 `advanced`, ≥ 85 `professional`.
- La classification **évolue** avec les nouvelles séances (recalcul sur l'historique roulant 28/90 j)
  et peut être recalculée via `POST /api/athlete/classification/evaluate` ; l'historique conserve
  `previousLevel`.

## 7. Interfaces IA futures (aucune collection en Phase 3)

Aucune donnée n'est écrite pour les services IA. Le fichier
`backend/app/services/ai_interfaces.py` définit des interfaces abstraites avec
`status = "not_integrated"` et la liste des données nécessaires (profil, mesures, objectifs,
activités, séances, aliments), documentées dans `PHASE_3_NEXT_STEPS.md`.

## 8. Cartographie collections existantes ↔ Phase 3

| Existant (inchangé) | Usage Phase 3 |
|---|---|
| `users` | identité, rôle, `idUtilisateur` (clé de liaison) |
| `sessions` | source de projection vers `athlete_activity_history` |
| `meal_logs`, `water_tracking` | lus (optionnel) pour les futurs modules IA nutrition |
| `exercises`, `foods`, `videos`, `feature_content` | catalogues inchangés |
| `refresh_sessions` | auth JWT/refresh inchangée |
