# Rapport — Analytique avancée & Dashboard Athlète 360°

Date : 2026-12-24
Branche : `phase/5-computer-vision-analytics`
Périmètre : PARTIE A du prompt maître (Quality Gate dashboard + moteur analytique + graphiques + export)

## 1. Résumé

- Le Dashboard Athlète 360° a été refondu autour d'un moteur analytique réutilisable exposé par FastAPI (`GET /api/athlete/analytics`, `GET /api/athlete/analytics/export.csv`), calculé uniquement à partir d'historiques réels MongoDB (`sessions`, `body_measurements`, `fitness_goals`, `athlete_activity_history`).
- Sept sections : Vue d'ensemble, Composition corporelle, Performance d'entraînement, Activité & régularité, Objectifs & progression, Répartition des entraînements, Récupération & bien-être, plus Mesures récentes.
- Toutes les cartes et KPI interactifs ouvrent un écran réel (drill-down) ; les périodes (7j, 30j, 3m, 6m, 1an, personnalisée) comparent la période courante à la période précédente équivalente.
- Aucune valeur simulée : données absentes → `null` / `available: false` avec explication (hydratation, sommeil, douleur non synchronisés côté serveur).
- Quality Gate validé sur téléphone réel Infinix HOT 20 (Android, 360 dp).

## 2. Backend (FastAPI + MongoDB)

### 2.1 Moteur analytique — `backend/app/athlete/analytics_service.py`

- Projection idempotente `project_sessions` : `sessions` → `athlete_activity_history` (clé `userId + source:'session_sync' + sourceId`, upsert) : aucun double comptage même après plusieurs appels.
- Périodes prédéfinies `7d/30d/3m/6m/1y` + `custom` (`from`, `to`, `from ≤ to`, `to` non futur, max 730 jours).
- `tzOffsetMinutes` (−720 à +840) pour un « jour local » correct ; période précédente de même durée.
- Indicateurs déterministes : séances, minutes, calories, jours actifs, régularité, absences, moyenne séances/semaine, séries (courante/record), variation de poids, IMC + interprétation, indice de charge, charge hebdomadaire, jours de repos, agrégations par type/intensité/jour/mois, nuage (durée × calories), calendrier journalier niveau 0–4.
- Signaux de récupération : chaque signal porte `available`, `source`, `note`.
- Filtrage systématique par l'utilisateur authentifié.

### 2.2 Routes — `backend/app/routers/athlete_analytics.py` (monté dans `backend/app/main.py`)

| Méthode | Route | Description |
|---|---|---|
| GET | `/api/athlete/analytics` | Charge utile complète (`range, generatedAt, availability, overview, body, training`) |
| GET | `/api/athlete/analytics/export.csv` | Export CSV serveur (UTF-8 BOM, séparateur `;`, pièce jointe), mention « aucune valeur simulée » |

Authentification `require_user` (401 sinon) ; requêtes invalides → 400.

### 2.3 Tests backend

`backend/tests/test_athlete_analytics_api.py` — 2 tests, tous passés (`2 passed`) :

- `test_analytics_auth_validation_and_empty` : 401, 400 sur périodes/dates invalides, état vide honnête (KPI `null`/`available:false`, calendrier à 0).
- `test_analytics_real_data_comparison_and_export` : données réelles, comparaison de périodes, idempotence de la projection, période personnalisée, export CSV, isolation entre deux utilisateurs.

## 3. Flutter

### 3.1 Nouveaux fichiers

| Fichier | Rôle |
|---|---|
| `lib/models/athlete_analytics.dart` | Modèles typés (`AthleteAnalytics.fromJson`, `.kpi(key)`, `.series(type)`, libellés FR) |
| `lib/widgets/charts/sport_analytics_charts.dart` | `BiGroupedBarChart`, `BiFunnelChart` (cliquable), `BiWaterfallChart` |
| `lib/pages/athlete/analytics_drilldown_pages.dart` | `BmiDetailPage`, `WeightHistoryPage`, `RegularityDetailPage`, `TrainingHistoryPage` |
| `test/widgets/athlete_analytics_test.dart` | Parsing (null/indisponible, objectifs, signaux, nuage) + widgets graphiques |

### 3.2 Fichiers modifiés

- `lib/pages/athlete/athlete_dashboard_360_page.dart` : réécriture du dashboard (7 sections, KPI cliquables, période comparée, personnalisée, export CSV via `SharePlus`, rechargement silencieux au retour des drill-downs, optimisation des libellés).
- `lib/services/athlete_profile_service.dart` : `getAnalytics(...)`, `exportAnalyticsCsv(...)`.
- `lib/services/mongo_api_service.dart` : `getBytes(...)` pour le CSV.
- `lib/widgets/charts/sport_bi_charts.dart` : axes du nuage de points alignés sur des pas « ronds » ; lisibilité des sous-libellés des jauges compactes.

### 3.3 Graphiques utilisés (tous alimentés par des données réelles)

Barres groupées (volume hebdo actuel vs précédent), barres empilées (intensité), anneau (répartition par type), ligne/aire (poids, IMC, tendance mensuelle, charge hebdomadaire), entonnoir (objectifs), cascade/waterfall (contribution des types), nuage de points (durée × calories), jauge radiale (score/classification, régularité), carte de chaleur calendaire (28 jours), sparklines KPI, tableau (mesures récentes). Chaque carte porte titre, sous-titre/unité, légende, état vide et état d'erreur ; hauteurs bornées (pas de défilement infini).

## 4. Documentation d'audit

- `docs/reports/DASHBOARD_UX_AUDIT.md`
- `docs/reports/CARD_NAVIGATION_MATRIX.md`
- `docs/reports/ANALYTICS_DATA_AUDIT.md`

## 5. Validation automatisée

- `flutter analyze` : 0 problème.
- `flutter test` : 153 tests passés (dont 7 nouveaux tests analytiques/graphiques).
- Backend : 2 tests d'API passés.
- Build : `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:8000` — OK.

## 6. Validation sur téléphone réel (Infinix HOT 20)

Compte de test : `test.phone@sportenergy.tn` (données de dev). Trois séances de validation ont été créées pour le compte de test (`dev-valid-sess-1..3` : 21–23/12/2026, 45/60/75 min, RPE 6/7/8, 280/360/440 kcal) afin de vérifier les états « avec données ». Elles ne concernent que le compte de test et peuvent être supprimées ensuite.

Vérifié sur appareil :

- Chargement du dashboard avec et sans séances de la période ; états vides honnêtes.
- Cartes KPI (Séances, Durée, Calories, Jours actifs) et cartes rapides (IMC, Poids, Objectifs, Régularité) → drill-down réel, retour avec conservation de la période et de la position de défilement.
- `BmiDetailPage`, `WeightHistoryPage`, `RegularityDetailPage` (périodes 30j/3m/6m/1an), `TrainingHistoryPage` (7j/30j/3m) : graphiques et listes réels, sans débordement.
- Période personnalisée via sélecteur de dates : bornes appliquées, période comparée affichée, KPI recalculés.
- Export CSV : la feuille de partage Android propose `sport-energy-analytics-2026-12-24.csv` (HTTP 200 côté serveur).
- Bouton Rafraîchir (sans crash), bouton Réévaluer (mise à jour sur place), retour arrière.
- Corrections issues du test réel : clés de période invalides (`90d`/`180d`), débordement d'une carte graphique (hauteur portée à 245 px), doublons d'axes du nuage de points, libellés FR tronqués, jauge « / 100 » chevauchant l'anneau, titre AppBar tronqué (`FittedBox`), variation de volume affichée « Nouveau » quand la période précédente est vide.

## 7. Limites connues (documentées, non masquées)

- Hydratation (SQLite local), sommeil et douleur/RPE ne sont pas synchronisés serveur : signaux `available: false` dans Récupération.
- Le sélecteur de dates Material s'affiche en anglais sur appareil dont la locale système n'est pas le français (libellés d'actions en français) ; la locale globale de l'app n'est pas forcée.
- Les mots de passe / secrets ne figurent dans aucun rapport ; `PROMPT_IDE_SPORT_ENERGY.md` et `SPORT_ENERGY_MASTER_SPEC.md` restent non suivis et ne seront pas commités.
- Aucun changement de schéma destructif : seule une collection de projection (`athlete_activity_history`) et l'index d'idempotence sont créés.

## 8. Conclusion Quality Gate

Les critères de la PARTIE A (cartes cliquables vers écrans réels, statistiques réelles, diversification des visualisations, adaptation mobile, états vides honnêtes, comparaison de périodes, filtres, export, validation sur téléphone) sont satisfaits. La Phase 5 peut démarrer.
