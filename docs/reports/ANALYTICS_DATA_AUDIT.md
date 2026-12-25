# Audit des données analytiques — Sport Energy

Date : 2026-12-24
Backend : FastAPI (`backend/app/athlete/analytics_service.py`, `backend/app/routers/athlete_analytics.py`)
Collections MongoDB Atlas : `sport_energy`

## 1. Principe

Le moteur analytique (`GET /api/athlete/analytics`) lit **uniquement des historiques réels** de l'utilisateur authentifié. Aucune valeur n'est simulée : une donnée absente reste `null` avec `available: false` et, pour les signaux de récupération, une note explicative.

## 2. Sources de données

| Domaine | Collection / source | Champs utilisés | Notes |
|---|---|---|---|
| Séances d'entraînement | `sessions` puis projection idempotente vers `athlete_activity_history` | `completed_at`, `duration_minutes`, `estimated_calories`, `workout_name`, `rpe` | Projection via `project_sessions` (clé `userId + source:'session_sync' + sourceId`) : aucun double comptage, même après plusieurs appels |
| Mesures corporelles | `body_measurements` via `measurements_service.serialize_measurement` | poids, taille, tour de taille, masse grasse, masse musculaire, date | Séries temporelles `body.series`, `weightSeries`, `bmiHistory` |
| Objectifs fitness | `fitness_goals` via `goals_service.serialize_goal` | statut effectif (dont expiration), progression, dates, valeurs | `goals.counts`, `goals.items` |
| Profil athlète | `athlete_profiles` / `users` | âge (pour l'interprétation IMC), sexe | Utilisé pour `bmi_interpretation` |
| Hydratation | Table locale SQLite `water_tracking` (Flutter) | non synchronisée serveur | Signal `hydration.available = false` |
| Sommeil | Aucune source | — | Signal `sleep.available = false` |
| Douleur / RPE subjectif | `rpe_feedback` / `pain_reports` locaux non agrégés | — | Signal `pain.available = false` |

## 3. Indicateurs calculés (tous déterministes)

| Indicateur | Formule / règle | Période |
|---|---|---|
| `sessions`, `minutes`, `calories` | Somme des événements de la période | Courante + précédente |
| `activeDays` | Nombre de jours locaux distincts avec ≥ 1 séance | Courante + précédente |
| `regularityPercent` | `activeDays / daysInRange × 100` | Courante + précédente |
| `absences` | `daysInRange − activeDays` | Courante |
| `sessionsPerWeekAvg` | `sessions / (daysInRange / 7)` | Courante + précédente |
| Séries (streak) | Jours consécutifs avec activité (en cours / record) | Courante |
| `weightChange` | Dernière pesée vs première pesée de la période précédente/fenêtre | Courante + précédente |
| `bmi` | `poids / (taille_m²)` + interprétation (âge pris en compte) | Dernière mesure |
| `loadIndex` | `hardDays × 1.5 + moderateDays × 1.0 + lightDays × 0.6` | Courante |
| `weeklyLoad` | Charge agrégée par semaine ISO (hard/moderate/light) | Courante |
| `restDays` | Jours sans activité | Courante |
| `byType`, `byIntensity`, `byWeekday`, `byMonth` | Agrégations d'événements | Courante (+ précédente pour `byType`) |
| `scatter` | Une séance = (durée, calories, date, type) | Courante |
| `calendar` | Chaque jour de la période avec niveau 0–4 (0 = aucun, 1 ≤ 15 min, 2 ≤ 30 min, 3 ≤ 60 min, 4 > 60 min) | Courante |

## 4. Périodes et fuseau horaire

- Périodes prédéfinies : `7d`, `30d`, `3m` (90 j), `6m` (180 j), `1y` (365 j).
- Période personnalisée : `period=custom&from=YYYY-MM-DD&to=YYYY-MM-DD`, dates requises, `from ≤ to`, `to` non future, durée max 730 jours. Sinon HTTP 400.
- `tzOffsetMinutes` : −720 à +840 (défaut 0) ; le « jour local » est calculé à partir de l'offset pour éviter les décalages de minuit.
- La période précédente couvre une durée identique immédiatement avant `from`.

## 5. Gestion des données manquantes

- `overview.kpis[].available` + `value: null` si indisponible (poids, IMC, calories sans séances valorisées).
- `availability {activity, measurements, goals, recovery}` au niveau racine.
- `body.latest` conserve les clés à `null` (ex. `bmi: null`) sans fabriquer de valeur.
- `consistency.calendar` renvoie tous les jours de la période avec `level: 0` si aucune séance.
- `recovery.signals` : chaque signal porte `available`, `source`, `note`.

## 6. Sécurité et permissions

- Toutes les routes exigent un jeton valide (`require_user` → 401 sinon).
- Chaque requête filtre sur l'identifiant de l'utilisateur authentifié : un autre utilisateur ne voit aucune donnée (test d'isolation dédié).
- L'export CSV est généré côté serveur, sans exposer d'identifiants ni de secrets ; il est transmis en pièce jointe (`Content-Disposition: attachment`).

## 7. Tests de non-régression

`backend/tests/test_athlete_analytics_api.py` :

- `test_analytics_auth_validation_and_empty` : 401, validation des requêtes invalides (400), état vide honnête (KPI à `null`/`available: false`, calendrier à 0, signaux indisponibles).
- `test_analytics_real_data_comparison_and_export` : données réelles, comparaison de périodes, idempotence de la projection, période personnalisée, export CSV, isolation entre utilisateurs.
