# SPORT ENERGY — WORKFLOW MASTER PLAN

## 1. Hiérarchie documentaire

En cas de conflit, appliquer cet ordre :

1. Sécurité, confidentialité, droits des utilisateurs et licences.
2. Cahier des charges Sport Energy : exigences métier et techniques.
3. Master Implementation Prompt : coordination IA, CV, datasets et intégration.
4. Visual Transformation : présentation visuelle, interactions 3D et préservation des écrans.
5. 3D PowerBI Analytics : indicateurs et visualisations par rôle.
6. Prompts de phase : procédure opérationnelle de la phase courante uniquement.

Le brief Power BI initial était surtout centré sur l'UI et les données existantes. Le périmètre a ensuite été élargi explicitement à l'IA/CV, au backend et aux pipelines. Cela n'autorise pas à développer ces domaines en parallèle : chaque bloc reste séquentiel.

## 2. Principes non négociables

- Auditer le dépôt réel avant toute modification.
- Ne pas reconstruire l'application.
- Préserver les quatre rôles annoncés : Athlète, Coach, Nutritionniste, Administrateur, sous réserve de confirmation dans le code.
- Préserver routes, parcours, données, règles métier et fonctionnalités existantes.
- Ne pas remplacer les données réelles par des nombres statiques.
- Pas de secrets dans Flutter, Git, logs, captures ou fichiers Markdown.
- Vérifier les licences des datasets, images, vidéos et modèles 3D.
- Aucun bouton décoratif, faux graphique ou modèle prétendument intelligent sans implémentation.
- Ne pas installer un package avant vérification de la version Flutter/Dart, maintenance, licence, taille et compatibilité.
- Une branche/commit par phase, petits changements réversibles.
- Exécuter les tests réellement possibles et publier les sorties.
- Une phase à la fois ; aucune phase suivante sans approbation.

## 3. Ordre obligatoire des phases

| Ordre | Phase | But | Livrable principal | Condition pour avancer |
|---|---|---|---|---|
| 0 | Audit sans modification | Comprendre le vrai dépôt, les features, risques, tests et données | `SPORT_ENERGY_AUDIT.md`, gap analysis, roadmap | Rapport relu et approuvé |
| 1 | Sécurité et fondations P0 | Secrets, données sensibles, validations, migrations, décisions architecture | `SECURITY_FOUNDATION_REPORT.md` | P0 traités ou risques acceptés explicitement |
| 2 | Acquisition des datasets | Inventorier, télécharger légalement, vérifier et cataloguer les données | catalogue, manifests, scripts et rapport | Sources/licences/qualité vérifiées |
| 3 | Nutrition data | Pipeline aliments, portions, recettes locales, calcul déterministe | base nutritionnelle versionnée + tests | Références nutritionnelles et calculs validés |
| 4 | Catalogue d'exercices et vidéos | Métadonnées, liens vidéo et droits d'affichage | catalogue d'exercices sourcé | Chaque média autorisé et fonctionnel |
| 5 | Computer Vision MVP | POC squat puis curl, pose, répétitions et feedback limité | évaluation CV et prototype | Résultats mesurés et limites acceptées |
| 6 | Ask Me Gym / RAG et IA nutrition | Sources, retrieval, réponses structurées, garde-fous et évaluations | corpus indexé, tests IA | Seuils d'évaluation atteints ou écarts acceptés |
| 7 | Coach adaptatif / Ramadan / récupération | Fonctionnalités métier priorisées, données et règles explicables | fonctionnalités unitaires avec tests | Validation fonctionnelle par sous-feature |
| 8 | Analytics Power BI | KPI et historiques par rôle basés sur données persistées | matrice KPI + dashboards réels | Formules, autorisations et périodes vérifiées |
| 9 | Expérience 3D | POC technique, anatomie segmentée et assets autorisés | viewer 3D réel | Interaction et performance prouvées |
| 10 | Redesign visuel complet | Design system puis écrans un par un | UI Flutter intégrée | Régression fonctionnelle complète |
| 11 | Stabilisation et release | tests, sécurité, performance, observabilité, sauvegardes | rapport release | critères de release satisfaits |

**Pourquoi cet ordre ?** Les données sont préparées avant les fonctionnalités qui en dépendent. Le POC CV est limité à deux exercices pour maîtriser le risque. Les dashboards arrivent après que les données et historiques soient fiables. Le redesign ne doit pas masquer les défauts fonctionnels.

## 4. Décomposition obligatoire par feature

Ne jamais demander « implémente toutes les features » en une seule tâche. À l'intérieur d'une phase, procéder ainsi :

1. confirmer le périmètre exact ;
2. identifier données, rôles, écrans, API, stockage et dépendances ;
3. définir critères d'acceptation ;
4. implémenter une seule feature ;
5. tester cette feature ;
6. vérifier la non-régression ;
7. produire le rapport ;
8. attendre l'approbation.

Pour la phase 7, traiter dans cet ordre et séparément :
- base de plats tunisiens/maghrébins ;
- mode Ramadan ;
- programme adaptatif ;
- mode hors ligne ;
- score de récupération ;
- carte musculaire et douleur uniquement après validation de la sécurité fonctionnelle.

## 5. Décisions qui ne doivent pas être inventées

Le cahier des charges indique que le choix backend, le pays de commercialisation, le modèle gratuit/Premium, le budget IA et le nombre d'utilisateurs doivent être décidés avant la mise en œuvre backend avancée. Antigravity doit :
- présenter les options et leurs conséquences ;
- relever ce qui est déjà en place dans le dépôt ;
- recommander une option argumentée ;
- demander une décision pour les choix métier/financiers qui ne peuvent pas être déduits.

Ne pas migrer vers Supabase, Firebase, NestJS ou FastAPI sans décision et plan de migration approuvé.

## 6. Modèle de rapport de fin de phase

Chaque rapport doit inclure :
- phase et objectif ;
- état : terminé / partiel / bloqué ;
- fichiers créés, modifiés ou supprimés ;
- raisons de chaque changement ;
- données et sources utilisées ;
- commandes réellement exécutées et sorties utiles ;
- tests passés/échoués/non exécutés ;
- captures ou mesures si pertinentes ;
- risques, limites et dette restante ;
- plan de retour arrière ;
- décision demandée à l'utilisateur.

Ne jamais écrire « tout fonctionne » sans preuve.

## 7. Critères transversaux de qualité

- Flutter format + analyze + tests.
- Parcours par rôle.
- états loading / empty / error / offline / success.
- contrôle des permissions et données personnelles.
- accessibilité et tailles d'écran.
- performance et mémoire.
- migrations testées sans perte.
- sources, versions et licences documentées.
- pas de données fictives en production.
