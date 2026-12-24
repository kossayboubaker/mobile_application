# PHASE 3 — Audit obligatoire (Étape 0)

**Projet** : Sport Energy — `tn.esprit.projetmobile`
**Branche** : `phase/3-smart-athlete-profile`
**Date** : 2026-12-24
**Statut** : audit terminé — aucune modification de code, de donnée ou de schéma effectuée pendant cet audit.

## 1. Sources examinées

### Rapports Phases 0, 1 et 2

- `docs/SPORT_ENERGY_AUDIT.md` — audit initial (Flutter 3.50.1, pages, sécurité de base, dettes).
- `docs/PHASE1_DATA_INVENTORY.md` — inventaire des données (catalogue exercices, aliments, vidéos, anatomie, specs CV, rapport ML).
- `docs/reports/PHASE1_SECURITY_FOUNDATION_REPORT.md` — fondations sécurité (JWT, rôles, rate limits, secrets hors Git).
- `docs/reports/PHASE_1_SECURITY_FASTAPI_REPORT.md` — socle FastAPI sécurisé.
- `docs/reports/PHASE2_PROFILE_MEASUREMENTS_REPORT.md` — profil / mesures (IMC, caméra taille, SQLite v9 à l'époque).
- `docs/reports/PHASE1_EXERCISE_MEDIA_REPORT.md`, `PHASE3_COMPUTER_VISION_REPORT.md`, `PHASE4_NUTRITION_VISION_REPORT.md`, `PHASE5_MONGODB_CV_ML_REPORT.md` — modules média/CV/nutrition/ML existants.
- `docs/phase-2/COLLECTIONS_AND_CONTRACTS.md` — collections MongoDB et contrats API.
- `docs/phase-2/LOT_1_REPORT.md` à `LOT_5_REPORT.md` — migration Express → FastAPI (parité validée, bascule production non effectuée).

### Code Flutter, backend, base

- `lib/` complet (modèles, services, providers, pages, widgets, routes) et `test/` (40 fichiers, 136 tests).
- FastAPI `backend/app/**` (routers `auth`, `users`, `catalog`, `health_data`, `admin`, `health`, `proxy`, helpers `security`, `serialization`, `errors`, `ratelimit`, `tokens`).
- Express `server/src/routes.js` (routes publiques/auth/catalogue/utilisateurs/IA/social).
- MongoDB Atlas `sport_energy` : collections réelles listées en § 3.

## 2. État actuel du projet

### 2.1 Stack technique

| Couche | Technologie |
|---|---|
| Mobile | Flutter 3.50.1, Dart ^3.9.2, provider ^6.0.5, fl_chart ^0.69.0, sqflite (SQLite local v13), http, flutter_secure_storage |
| API de référence | Express 4.21 sur `:3000` (MongoDB driver 7.10.1, bcryptjs, jsonwebtoken) |
| API cible | FastAPI 0.115 / Pydantic 2.10.5 sur `:8000` (pymongo 4.20.3, bcrypt, PyJWT, httpx) |
| Base | MongoDB Atlas `sport_energy` (MongoDB 8.0.40) |
| Appareil de test | Infinix HOT 20 (`09725372AV003261`), PC `192.168.1.116` |

### 2.2 Collections MongoDB Atlas existantes (vérifiées en direct)

`users`, `refresh_sessions`, `password_resets`, `sessions`, `meal_logs`, `water_tracking`,
`exercises`, `foods`, `videos`, `feature_content`, `publications`, `publication_comments`.

**Aucune** collection `athlete_profiles`, `body_measurements`, `fitness_goals`,
`athlete_activity_history` ou `athlete_assessments` n'existe aujourd'hui. Aucun changement de schéma
ni script de migration n'est donc nécessaire : la Phase 3 crée des collections **nouvelles et
additives**.

### 2.3 Profil utilisateur déjà disponible

- Collection `users` : `idUtilisateur`, `nom`, `prenom`, `email`, `motDePasse` (haché),
  `role` (Athlete, Coach, Nutritionniste, Doctor, Admin…), `isActive`, `createdAt`, `preferences`
  (map libre), `profileImage`, `bio`, et un **instantané** `height`, `weight`, `age`, `gender`
  (`Male`/`Female`/`Other`) — ces quatre champs sont majoritairement `null` chez les comptes existants.
- Flutter `Utilisateur` (`lib/models/utilisateur.dart`) reflète ces champs.
- Le client met à jour `height/weight/age/gender` via SQLite local (`DatabaseHelper.updateUserIMCData`)
  et non via l'API : la donnée n'est pas centralisée en MongoDB.
- `AuthProvider.refreshUser()` recharge l'utilisateur soit depuis `/api/auth/me` (session API active),
  soit depuis le cache SQLite local.

### 2.4 Mesures corporelles et IMC existants

- Modèle `BodyMeasurement` (`lib/models/body_measurement.dart`) : bornes de validation
  (taille 50–280 cm, poids 2–650 kg, âge 5–120), `parseLocalizedNumber`, `calculateBmi`,
  `adultBmiCategory` (uniquement ≥ 18 ans), `needsUnitConfirmation`.
- Stockage : **SQLite local uniquement** (`body_measurements` : `id`, `userId`, `height`, `weight`,
  `imc`, `recordedAt`, `source` (`manual`, `manual_correction`, `camera_estimate_confirmed`),
  `isValidated`), version de schéma 13.
- `IMCCard` (`lib/widgets/imc_card.dart`) : saisie taille / poids / âge / genre (Dropdown Male/Female/Other).
- `AthleteProfilePage` : carte IMC, historique IMC (LineChart local), sauvegarde locale uniquement.
- `BodyMetricsPage` : poids, taille, IMC, masse grasse et masse musculaire (vides, bandeau démo).
- Prototype caméra Android (ML Kit) d'estimation de taille, marqué expérimental.

### 2.5 Composants Flutter et graphiques déjà développés (à réutiliser)

`lib/widgets/charts/sport_bi_charts.dart` fournit une bibliothèque riche, déjà testée
(`test/widgets/bi_charts_test.dart`) :

| Composant | Type de graphique |
|---|---|
| `BiAreaTrendChart` | Line/Area Chart |
| `BiBarComparisonChart`, `BiStackedBarChart` | Bar Chart |
| `BiDonutBreakdownChart` | Pie/Donut Chart |
| `BiRadarProfileChart` | Radar Chart |
| `BiCalendarHeatmap` | Calendrier d'activité |
| `BiKpiSparkCard`, `BiTrendDelta` | KPI + évolution |
| `BiRadialGauge` | Jauge |
| `BiPeriodFilterBar` + `BiPeriodFilter` | Filtres `today`, `days7`, `days30`, `days90`, `year`, `all` |
| `BiChartCard`, `BiDataTableCard`, `BiCategoryValue` | Conteneurs |

Déjà utilisés dans `AthleteHomeDashboardView`, `ProgressChartsPage` et `BodyMetricsPage`.

**Écart à combler** : le filtre existant propose 90 jours mais pas 180 jours (6 mois) ; la Phase 3
ajoutera le filtre 6 mois (7 j / 30 j / 3 mois / 6 mois / 1 an) sans casser l'existant.

### 2.6 Services de statistiques et d'activité existants

- `AthleteDashboardProvider` : séance du jour, stats hebdo (séances, calories, progression),
  repas/programmes assignés, rapport PDF.
- `WorkoutService`, `NutritionService`, `SessionSyncRepository` : sync `POST/GET /api/sessions`.
- `DatabaseHelper` : `getBodyMeasurementsForUser`, `getRpeSessionsForUser`, `getPainReportsForUser`,
  `countCompletedSessionsForAthlete`, `saveUserIMCDataAndRecordMeasurement`, etc.
- Collections `sessions` (MongoDB) : séances terminées synchronisées (`id`, `athlete_id`,
  `workout_id`, `workout_name`, `completed_at`, `duration_minutes`, `rpe`, `estimated_calories`,
  `synced_at`).

### 2.7 Backend FastAPI : briques réutilisables

- `security.py` : `require_user`, `require_roles`, `public_user`, JWT HS256 partagé avec Express.
- `serialization.py` : `iso_js`, `js_number`, `to_str`, `ok`, `with_id`, `clamp_limit`, `read_json_body`.
- `errors.py` : `ApiError` + handlers `{"error": ...}`.
- `ratelimit.py` : limiteurs par IP réutilisables.
- `db.py` : `get_db()` (MongoDB Atlas, `tz_aware=True`).
- Routers montés sous `/api` dans `main.py` ; proxy de secours optionnel vers Express.

## 3. Écarts par rapport aux exigences Phase 3

| Exigence Phase 3 | État actuel | Action |
|---|---|---|
| Profil sportif complet (niveau, expérience, sport, objectifs, disponibilité, équipement, préférences alimentaires, restrictions/blessures) | Absent | Créer `athlete_profiles` + API + UI |
| Date de naissance + âge calculé | Absent (`age` saisi manuellement) | Ajouter `birthDate`, âge calculé serveur |
| Mesures centralisées MongoDB (taille, poids, tour de taille/poitrine/bras/cuisses, masse grasse/musculaire, source, validation, unité) | SQLite local uniquement, quelques champs | Créer `body_measurements` + API + UI, conserver le flux local |
| Moteur d'objectifs (7 types, historique, progression, évaluation, statut, dates) | Absent (seulement `goalProgress` hebdo calculé) | Créer `fitness_goals` + moteur + UI |
| Classification athlète évolutive (expérience, fréquence, régularité, historique, objectifs) | Niveau fixe dans `user.preferences` au mieux | Moteur règles + `athlete_assessments` |
| Dashboard athlète enrichi + Line/Bar/Pie/Radar/Area + filtres 7j/30j/3m/6m/1a | Dashboard existant partiel, pas de radar capacités ni filtres 6m | Étendre dashboard en réutilisant `sport_bi_charts.dart` |
| Interfaces services IA futures (sans fausse IA) | Routes IA Express `/ai/*` existantes ; pas d'interfaces | Créer interfaces + statut `not_integrated` + documentation |
| Privacy des données physiques | Pas de règles dédiées | Ownership strict (owner/admin), flag `shareWithCoach` explicite |

## 4. Fonctionnalités à compléter plutôt qu'à recréer

1. **Mesures** : réutiliser `BodyMeasurement` (bornes, `calculateBmi`, catégories IMC adulte) et le
   schéma SQLite local ; ajouter la centralisation MongoDB et les mesures de circonférence / composition.
2. **Graphiques** : réutiliser `sport_bi_charts.dart` (aucun nouveau moteur de chart).
3. **Filtres de période** : étendre proprement pour 7 j / 30 j / 3 mois / 6 mois / 1 an.
4. **Authentification** : réutiliser JWT, `require_user`, `MongoApiService` (refresh single-flight).
5. **Séances** : réutiliser la collection `sessions` comme source d'historique d'activité ;
   `athlete_activity_history` stocke les événements dérivés/ajoutés sans modifier `sessions`.
6. **Profil** : ne pas casser `users` ni `Utilisateur` ; `athlete_profiles` est une collection dédiée
   liée par `userId = idUtilisateur`.
7. **IMC / images démo** : conserver les écrans existants et les brancher sur l'API quand une
   session est active, avec repli local.

## 5. Contraintes et risques identifiés

| Risque | Niveau | Mitigation |
|---|---|---|
| Données physiques sensibles exposées | Élevé si mal protégé | Ownership strict (`userId` = jeton), admin uniquement en lecture, jamais dans les endpoints publics, pas de logs de valeurs |
| Double source de vérité (SQLite vs MongoDB) | Moyen | MongoDB = source de vérité serveur ; SQLite = cache local ; synchro explicite, pas de double écriture silencieuse |
| Comptes existants sans profil | Faible | `GET /api/athlete/profile` renvoie un profil vide `completed: false`; création à la première sauvegarde |
| Tests écrivant sur Atlas | Faible | Comptes uniques `f3-test-*@sportenergy.test` + nettoyage `finally` comme en Phase 2 |
| Calculs de santé (IMC, % masse grasse) mal interprétés | Moyen | Limites d'interprétation explicites (âge, sportifs, grossesse), estimations distinguées des mesures (`isEstimated`, `validationStatus`) |
| Release APK lint tiers (camera_android_camerax) | Moyen (build) | Déjà documenté Phase 2 ; validation en APK debug |
| Complexité dashboard | Moyen | Réutiliser la bibliothèque de charts existante et ajouter des sections isolées + tests widget |

## 6. Conclusion de l'audit

Le socle est sain et largement réutilisable : bibliothèque de graphiques complète, modèle de
mesures validé, API FastAPI sécurisée en parité Express, sync séances existante. Les briques
manquantes sont nouvelles et **additives** : profil athlète intelligent, mesures centralisées,
objectifs, classification évolutive, dashboard enrichi et interfaces IA futures.

Voir :
- `PHASE_3_DATA_MODEL.md` — modèle de données et collections proposées.
- `PHASE_3_IMPLEMENTATION_PLAN.md` — plan de lots indépendants et critères de validation.
