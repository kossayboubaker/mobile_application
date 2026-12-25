# Matrice de navigation des cartes — Dashboard Athlète 360°

Date : 2026-12-24
Fichier source : `lib/pages/athlete/athlete_dashboard_360_page.dart`

Chaque carte interactive du dashboard ouvre un écran réel, respecte le retour arrière et **recharge les données** au retour (`Navigator.pushNamed` / `MaterialPageRoute` suivi de `_loadAll()`).

## 1. Cartes et actions

| Élément | Type | Action | Destination | Données affichées | État vide / erreur |
|---|---|---|---|---|---|
| Bouton « Modifier » (Profil physique) | Bouton | `_open` | `AppRoutes.smartAthleteProfile` → `SmartAthleteProfilePage` | Profil complet + complétude | `EmptyState` serveur non connecté |
| Bouton « Réévaluer » (Classification) | Bouton | `_evaluate` | API `POST` classification, mise à jour sur place | Niveau, score /100, programme, séances/sem. | Snackbar message API |
| Sélecteur de période (7j/30j/3m/6m/1an) | Chips | `_loadRange` | API `GET /athlete/analytics?period=…` | Toutes les sections | Snackbar en cas d'erreur, retour à 30j |
| Période « Personnalisé » | Chip | `_pickCustomRange` | `showDateRangePicker` puis API `period=custom&from=&to=` | Toutes les sections | Limité à 730 jours, pas de futur |
| KPI « Séances » | Carte | `_openPage` | `TrainingHistoryPage` | KPI + delta vs période précédente | État vide « Aucune activité » |
| KPI « Minutes » | Carte | `_openPage` | `TrainingHistoryPage` | Minutes + delta | Idem |
| KPI « Calories » | Carte | `_openPage` | `TrainingHistoryPage` | Calories + delta (ou « — » si indisponible) | Idem |
| KPI « Jours actifs » | Carte | `_openPage` | `RegularityDetailPage` | Jours actifs / durée période | Idem |
| Carte « IMC » | Carte | `_openPage` | `BmiDetailPage` | IMC, catégorie, dernière mesure | « Non disponible » + action ajouter mesure |
| Carte « Poids » | Carte | `_openPage` | `WeightHistoryPage` | Poids, date dernière mesure | « Non disponible » + action |
| Carte « Objectifs » | Carte | `_open` | `AppRoutes.fitnessGoals` → `FitnessGoalsPage` | Actifs / atteints / abandonnés | État vide géré par la page |
| Carte « Régularité » | Carte | `_openPage` | `RegularityDetailPage` | % régularité, jours actifs, absences | État vide + « Voir mes séances » |
| Bouton « Détail » évolution du poids | Bouton | `_openPage` | `WeightHistoryPage` | Série réelle de poids | Message vide + « Ajouter une mesure » |
| Bouton « Détail » évolution IMC | Bouton | `_openPage` | `BmiDetailPage` | Historique IMC estimé | Masqué si historique vide |
| Bouton « Séances » (volume hebdo) | Bouton | `_openPage` | `TrainingHistoryPage` | Barres groupées actuelle/précédente | Message vide |
| Carte « Indicateurs de régularité » | Carte | `_openPage` | `RegularityDetailPage` | Jauge, jours actifs, absences, séries | — |
| Bouton « Détail » calendrier | Bouton | `_openPage` | `RegularityDetailPage` | Calendrier 28 jours + période complète | Message vide |
| Bouton « Voir les programmes » (état vide activité) | Bouton | `_open` | `AppRoutes.workouts` | — | Affiché uniquement sans activité |
| Carte « Synthèse des objectifs » / « Gérer » | Carte / bouton | `_open` | `AppRoutes.fitnessGoals` | Compteurs, entonnoir, progression moyenne | « Créer un objectif » |
| Étape de l'entonnoir Objectifs | Barre cliquable | Sélection locale | Affiche le détail de l'étape | — | — |
| Ligne d'objectif actif | Carte | `_open` via « Gérer » | `FitnessGoalsPage` | Titre, échéance, valeurs, barre de progression | — |
| Bouton « Ajouter » mesures | Bouton | `_open` | `AppRoutes.addMeasurement` | Tableau des 12 dernières mesures | Tableau vide masqué par message |
| Bouton AppBar « Exporter CSV » | Bouton | `_exportCsv` + `SharePlus` | API `GET /athlete/analytics/export.csv` → fichier temporaire partagé | Export complet de la période | Snackbar si échec |
| Bouton AppBar « Rafraîchir » | Bouton | `_loadAll` + `RefreshIndicator` | Recharge profil, classification, mesures, analytique | — | Écran `ErrorState` avec « Réessayer » |

## 2. Navigation interne des pages de drill-down

| Page | Action | Destination |
|---|---|---|
| `BmiDetailPage` | « Ajouter une mesure » | `AppRoutes.addMeasurement` puis rechargement |
| `WeightHistoryPage` | « Ajouter une mesure » | `AppRoutes.addMeasurement` puis rechargement |
| `RegularityDetailPage` | Chips 30j/90j/180j/1an | Rechargement analytique |
| `RegularityDetailPage` | Jour du calendrier | Info-bulle locale (date, séances, minutes) |
| `RegularityDetailPage` | « Voir mes séances » (état vide) | `AppRoutes.workouts` |
| `TrainingHistoryPage` | Chips 7j/30j/3m | Rechargement analytique |
| `TrainingHistoryPage` | Séance de la liste | Consultation de la séance (données réelles `listActivity`) |

## 3. Garanties

- Aucune carte décorative présentée comme cliquable sans action réelle.
- Les cartes sans donnée expliquent la raison et proposent une action (ajouter une mesure, créer un objectif, voir les programmes).
- Le bouton retour conserve l'état du dashboard (période sélectionnée) et déclenche un rechargement pour refléter les modifications faites dans les écrans enfants.
- Les pages protégées restent soumises aux permissions existantes (rôles, `AuthProvider`, `RouteGuard`).
