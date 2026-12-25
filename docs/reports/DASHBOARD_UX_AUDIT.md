# Audit UX des Dashboards — Sport Energy

Date : 2026-12-24
Branche : `phase/5-computer-vision-analytics`
Périmètre : dashboards Flutter (athlète, profil, statistiques, mesures, objectifs, historique, bibliothèque d'exercices, coach, nutritionniste, médecin, admin).

## 1. Méthode

Revue statique de toutes les pages `lib/pages/**` + `lib/routes/app_routes.dart`, puis validation sur appareil physique Infinix HOT 20 (360 dp de large). Chaque écran a été évalué sur :

1. hiérarchie visuelle et lisibilité ;
2. cliquabilité réelle des cartes et boutons ;
3. états vide / chargement / erreur ;
4. provenance des données (réelle vs simulée) ;
5. cohérence entre pages et respect des rôles ;
6. comportement sur petit écran (débordements, hauteurs de graphiques).

## 2. Constats par écran

| Écran | Fichier | Constat initial | Action |
|---|---|---|---|
| Dashboard athlète 360° | `lib/pages/athlete/athlete_dashboard_360_page.dart` | KPI non cliquables ; pas de comparaison de période ; pas de période personnalisée ; pas de drill-down ; sections peu hiérarchisées | **Refondu** : 7 sections, KPI cliquables, comparaison vs période précédente, période personnalisée, export CSV, états vides explicites |
| Drill-down analytiques | `lib/pages/athlete/analytics_drilldown_pages.dart` | **Inexistants** | **Créés** : IMC, poids, régularité, historique d'entraînement |
| Profil athlète | `lib/pages/athlete/smart_athlete_profile_page.dart` | Formulaire complet, sections claires, mode hors ligne explicite | Conservé ; accessible depuis la carte Profil |
| Mesures corporelles | `lib/pages/athlete/add_measurement_page.dart` | Saisie manuelle / estimation caméra distinguées, validation locale | Conservé ; bouton « Ajouter » présent dans le dashboard |
| Objectifs fitness | `lib/pages/athlete/fitness_goals_page.dart` | Liste et gestion réelles, état vide géré | Conservé ; carte Objectifs cliquable |
| Historique entraînement | `lib/pages/athlete/analytics_drilldown_pages.dart` (`TrainingHistoryPage`) | Pas de page dédiée depuis le dashboard | **Créé** |
| Statistiques / progression | `lib/pages/progress/progress_page.dart`, `progress_charts_page.dart`, `body_metrics_page.dart` | Pages accessibles par routes dédiées | Conservé ; cohérent avec les nouveaux graphiques |
| Bibliothèque d'exercices | `lib/pages/workout/exercice_library_page.dart`, `exercice_detail_page.dart` | Catalogue réel + médias | Conservé ; cible de l'état vide « Voir les programmes » |
| Dashboard coach | `lib/pages/coach/coach_programs_page.dart` | Accès programmes/équipe/assignation | Conservé |
| Dashboard nutritionniste | `lib/pages/nutritionist/nutritionist_dashboard_page.dart` | Tuiles vers athlètes, repas, plans | Conservé |
| Dashboard médecin | `lib/pages/doctor/doctor_dashboard_page.dart` | Rapports douleur/RPE via dépôt local et `DatabaseHelper` | Conservé |
| Dashboard admin | `lib/pages/admin/admin_dashboard_page.dart` | Statistiques locales SQLite, tuiles vers utilisateurs, rôles, audit, réglages, équipes, programmes | Conservé |

## 3. Problèmes UX corrigés dans le dashboard athlète

- **Cartes KPI inertes** → chaque KPI ouvre désormais l'écran de détail correspondant (séances/minutes/calories → historique d'entraînement ; jours actifs → régularité ; IMC → détail IMC ; poids → historique de poids ; objectifs → objectifs fitness).
- **Aucune comparaison de période** → bandeau « Du … au … • comparé au … » + badges de variation (`+X %`, `Nouveau`) sur les KPI.
- **Périodes limitées** → ajout de `custom` avec sélecteur de dates (max 730 jours, pas de date future).
- **Valeurs à 0 trompeuses** → les KPI indisponibles affichent `—` / « Non disponible » et une explication (ex. « Ajouter taille et poids »).
- **Graphiques monotones** → introduction de barres groupées, entonnoir, cascade (waterfall), anneau, barres empilées, nuage de points, jauge radiale, aire, calendrier de chaleur.
- **Pas d'export** → bouton d'export CSV (fichier réel généré côté FastAPI, BOM UTF-8, séparateur `;`).
- **États vides** → messages dédiés + action concrète (ex. « Ajouter une mesure », « Voir les programmes », « Créer un objectif »).
- **Cohérence visuelle** → tokens `SportEnergyColors` / `SportEnergyTextStyles`, cartes `SportEnergyCard`, titres de section avec icône, espacement 16/22 px, textes tronqués proprement (`maxLines` + `ellipsis`).

## 4. Points de vigilance restants (hors périmètre de cette étape)

- Le thème clair n'est pas encore activé globalement : l'application démarre en thème sombre Sport Energy ; les contrastes des nouveaux composants ont été vérifiés sur le thème sombre.
- Les données d'hydratation, de sommeil et de douleur ne sont pas agrégées côté FastAPI : elles sont affichées comme **indisponibles** dans « Récupération & bien-être » au lieu d'être estimées.
- Les animations sont volontairement sobres (pas d'animation décorative sur les graphiques) pour préserver la lisibilité pendant l'effort.

## 5. Validation

- `flutter analyze` : 0 issue.
- `flutter test` : suite complète verte (voir `ADVANCED_ANALYTICS_REPORT.md`).
- Validation appareil : voir section « Validation sur appareil » du rapport analytique.
