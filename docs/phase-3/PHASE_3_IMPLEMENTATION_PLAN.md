# PHASE 3 — Plan d'implémentation par lots

**Branche** : `phase/3-smart-athlete-profile`
**Principe** : lots indépendants, testés avant passage au lot suivant ; aucune régression des
fonctionnalités existantes ; aucun changement destructif de schéma ; secrets jamais dans Git.

## Vue d'ensemble

| Lot | Étape Phase 3 | Contenu | Validation |
|---|---|---|---|
| 0 | Étape 0 | Audit obligatoire (`PHASE_3_AUDIT.md`, `PHASE_3_DATA_MODEL.md`, ce plan) | Relecture, aucun code modifié |
| 1 | Étape 1 + socle Étape 6 | Backend `athlete_profiles` (Pydantic, JWT, ownership, RBAC lecture, OpenAPI) | pytest dédiés |
| 2 | Étape 2 | Backend `body_measurements` (simple + lot, IMC calculé, unités, sources, validation status, pagination, séries) | pytest dédiés |
| 3 | Étape 3 | Backend `fitness_goals` (CRUD, historique progression, évaluation déterministe, réalisme) | pytest dédiés |
| 4 | Étape 4 | Backend classification athlète + `athlete_activity_history` + `athlete_assessments` | pytest dédiés |
| 5 | Étape 7 | Interfaces services IA futures + endpoint capacités honnête (`not_integrated`) | pytest + doc |
| 6 | Étape 1–3 (UI) | Flutter : modèles + service API + écrans profil sportif, mesures, objectifs ; branchement IMC existant | `flutter analyze`, `flutter test` |
| 7 | Étape 5 | Flutter : dashboard athlète enrichi (Line/Bar/Pie/Radar/Area + filtres 7j/30j/3m/6m/1a) | widget tests + analyze |
| 8 | Étape 8 | Validation complète : pytest, `flutter analyze`, `flutter test`, APK debug, Infinix HOT 20, non-régression Express/FastAPI | rapport de test |
| 9 | Étape 9 | Documentation finale (`PHASE_3_REPORT.md`, `PHASE_3_API_DOCUMENTATION.md`, `PHASE_3_MONGODB_SCHEMA.md`, `PHASE_3_TEST_REPORT.md`, `PHASE_3_NEXT_STEPS.md`) | commit final |

## Détail des lots

### Lot 0 — Audit (terminé)
Livrables : `docs/phase-3/PHASE_3_AUDIT.md`, `PHASE_3_DATA_MODEL.md`, `PHASE_3_IMPLEMENTATION_PLAN.md`.

### Lot 1 — Smart Athlete Profile (backend)
- `backend/app/athlete/__init__.py`, `schemas.py` (modèles Pydantic), `profile_service.py`.
- `backend/app/routers/athlete_profile.py` :
  - `GET /api/athlete/profile` — profil de l'utilisateur courant (vide `completed: false` si inexistant), âge et IMC calculés, complétude.
  - `PUT /api/athlete/profile` — création/remplacement complet validé.
  - `PATCH /api/athlete/profile` — mise à jour partielle validée.
  - `GET /api/athlete/profiles/{userId}` — Admin, ou Coach si `shareWithCoach: true` (profil seul, 403 sinon).
- Champs : identité, `birthDate` + âge calculé, taille, poids, genre, niveau sportif, expérience, sports, objectifs déclarés, disponibilité hebdomadaire, préférences d'entraînement, équipement, préférences alimentaires, restrictions, blessures, `shareWithCoach`.
- Sécurité : JWT obligatoire (`401`), ownership strict, `userId` forcé au jeton, jamais de données physiques dans les routes publiques.
- Tests : `backend/tests/test_athlete_profile_api.py` — validation (bornes, dates), âge calculé, upsert, ownership, RBAC, lecture admin/coach, absence de fuite.

### Lot 2 — Body Progress Tracking (backend)
- `backend/app/athlete/measurements_service.py`, `backend/app/routers/athlete_measurements.py` :
  - `POST /api/athlete/measurements` — mesure simple (type, valeur, unité, date, source, notes).
  - `POST /api/athlete/measurements/batch` — relevé multiple (poids, taille, tours, % gras, masse musculaire) + IMC calculé si poids + taille.
  - `GET /api/athlete/measurements` — pagination `limit/offset`, filtres `type`, `from`, `to` (`YYYY-MM-DD`), tri `measuredAt` desc.
  - `GET /api/athlete/measurements/latest` — dernières valeurs par type + IMC + interprétation avec limites.
  - `GET /api/athlete/measurements/series?type=weight&range=7d|30d|3m|6m|1y|all` — série pour graphiques.
  - `DELETE /api/athlete/measurements/{id}` — propriétaire uniquement.
- Règles : unité imposée par type, bornes §3.1 du modèle de données, `isEstimated`/`validationStatus` distincts (manuel validé, caméra non confirmée `pending`), mise à jour cohérente du poids/taille du profil, pas d'IMC saisi manuellement.
- Tests : `backend/tests/test_athlete_measurements_api.py` — bornes/unités/type, estimation non présentée comme mesure, IMC calculé, séries/plages, pagination, ownership (403/404), mise à jour profil.

### Lot 3 — Smart Goal Engine (backend)
- `backend/app/athlete/goals_service.py`, `backend/app/routers/athlete_goals.py` :
  - `GET /api/athlete/goals` — pagination, filtre `status`, tri `targetDate`.
  - `POST /api/athlete/goals` — création + évaluation réaliste/progressive/adaptée (7 types, dates, valeurs cibles).
  - `GET /api/athlete/goals/{id}`, `PATCH /api/athlete/goals/{id}` — modification validée.
  - `POST /api/athlete/goals/{id}/progress` — ajout d'un point d'historique, calcul progression, passage automatique à `achieved` à 100 %, note d'évaluation.
  - `POST /api/athlete/goals/{id}/cancel` — annulation douce (pas de suppression).
- Tests : `backend/tests/test_athlete_goals_api.py` — 7 types, validation dates, réalisme (perte de poids trop rapide → avertissement), progression et inversion cible, statut atteint, historique, ownership/RBAC.

### Lot 4 — Athlete Classification (backend)
- `backend/app/athlete/classification_service.py`, `activity_service.py`.
- `backend/app/routers/athlete_classification.py` :
  - `GET /api/athlete/activity/summary?range=...` — statistiques par semaine, répartition par type, jours actifs, régularité (projette `sessions` de façon idempotente dans `athlete_activity_history`).
  - `GET /api/athlete/activity` — historique paginé.
  - `POST /api/athlete/classification/evaluate` — calcule et archive une évaluation.
  - `GET /api/athlete/classification/current` — dernière évaluation (ou calcule à la volée si aucune).
  - `GET /api/athlete/classification/history` — historique paginé.
- Moteur déterministe (`rule-based-v1`) : expérience, fréquence 28 j, régularité, volume 90 j, objectifs, capacités ; niveaux beginner/amateur/intermediate/advanced/professional ; `programTier` et `volumeGuidance` distincts (pro ≠ débutant).
- Tests : `backend/tests/test_athlete_classification_api.py` — débutant vs professionnel (tiers différents), évolution après ajout de séances, déterminisme, ownership, historique.

### Lot 5 — Interfaces IA futures (Étape 7)
- `backend/app/services/ai_interfaces.py` : abstractions `FitnessRecommendationService`, `NutritionRecommendationService`, `ComputerVisionAssessmentService`, `PredictiveMlService`, `AiCoachService` avec `capabilities()` → `status: "not_integrated"`, entrées requises, sorties attendues.
- Endpoint `GET /api/athlete/ai/capabilities` (authentifié) : liste honnête des services, aucun résultat simulé, aucune écriture.
- Tests : `backend/tests/test_ai_interfaces.py` — statut non intégré, aucune donnée inventée, auth requise.

### Lot 6 — Flutter : profil, mesures, objectifs
- Modèles : `lib/models/athlete_profile.dart`, `lib/models/athlete_measurement.dart` (ou extension de `body_measurement.dart` sans le casser), `lib/models/fitness_goal.dart`, `lib/models/athlete_classification.dart`.
- Service : `lib/services/athlete_profile_service.dart` (MongoApiService, `auth: true`, gestion erreurs/réseau, aucune donnée si non authentifié).
- Pages :
  - `lib/pages/profile/smart_athlete_profile_page.dart` — formulaire complet validé, âge calculé affiché, mention de confidentialité.
  - `lib/pages/progress/add_measurement_page.dart` — saisie multi-mesures (manuel/estimé), historique serveur + local.
  - `lib/pages/progress/fitness_goals_page.dart` — liste, création/édition, progression, statut, évaluation.
  - Intégration dans `AthleteProfilePage` (accès aux nouveaux écrans + enregistrement IMC existant envoyé aussi à l'API) et `BodyMetricsPage`/`ProgressChartsPage` (données API en priorité, repli local).
- Routes ajoutées dans `app_routes.dart` + `main.dart` (sans modifier les routes existantes).
- Tests : modèles (validation/parsing), service mocké ou tests widgets des formulaires.

### Lot 7 — Flutter : Athlete Dashboard enrichi (Étape 5)
- Page/composants : tableau de bord athlète 360 accessible depuis le dashboard et le profil :
  - Profil physique + niveau sportif (classification) + confidentialité.
  - Objectifs actifs et atteints, progression.
  - Filtres 7 jours / 30 jours / 3 mois / 6 mois / 1 an.
  - Line Chart évolution du poids, Area Chart tendance IMC/progression, Bar Chart activité hebdomadaire, Pie Chart répartition des activités, Radar Chart capacités sportives **uniquement si des capacités sont réellement déclarées/mesurées** (sinon message explicite « non mesuré »).
  - Calendrier d'activité (`BiCalendarHeatmap`), stats hebdomadaires/mensuelles, indicateurs de régularité, historique des mesures.
- Réutilisation de `sport_bi_charts.dart` ; ajout du filtre 6 mois sans casser `BiPeriodFilter` existant.
- Tests : `test/widgets/athlete_dashboard_360_test.dart` (présence des 5 graphiques, filtres, état vide sans fausse donnée).

### Lot 8 — Qualité et validation (Étape 8)
- `python -m pytest backend/tests -q`.
- `flutter analyze` (0 problème), `flutter test` (tous verts).
- Non-régression Express (`npm run smoke`, `security:test`, `refresh:test`) et parité FastAPI (inchangée).
- APK debug construit et installé sur Infinix HOT 20 ; parcours : connexion → profil sportif → saisie mesures → création objectif → classification → dashboard 360 → redémarrage (persistance) → déconnexion.
- `PHASE_3_TEST_REPORT.md`.

### Lot 9 — Documentation (Étape 9)
- `docs/phase-3/PHASE_3_REPORT.md`
- `docs/phase-3/PHASE_3_API_DOCUMENTATION.md`
- `docs/phase-3/PHASE_3_MONGODB_SCHEMA.md`
- `docs/phase-3/PHASE_3_TEST_REPORT.md`
- `docs/phase-3/PHASE_3_NEXT_STEPS.md`

## Points de vigilance permanents

- Aucun secret dans Git ; aucun secret dans les rapports/logs.
- Ne pas toucher aux routes Express ; les nouveaux modules sont FastAPI-only, additionnels.
- Tester chaque lot avant le suivant, commit par lot sur `phase/3-smart-athlete-profile`.
- Ne pas committer `PROMPT_IDE_SPORT_ENERGY.md` ni `SPORT_ENERGY_MASTER_SPEC.md` (non suivis).
- Arrêt et alerte si perte de données, régression critique ou échec de sécurité.
