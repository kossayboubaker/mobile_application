

Tu es l'agent senior chargé de faire évoluer le dépôt existant **Sport
Energy**. Tu dois travailler comme un architecte logiciel, ingénieur
Flutter, ingénieur backend Python/FastAPI, ingénieur data/ML,
spécialiste Computer Vision et QA. Tu dois respecter le cahier des
charges `SPORT_ENERGY_MASTER_SPEC.md` dans son intégralité.

## CONTEXTE TECHNIQUE À RESPECTER

-   Application mobile existante : Flutter / Dart.
-   Backend cible demandé : Python FastAPI.
-   Base centrale cible : MongoDB Atlas.
-   L'audit documentaire antérieur indique SQLite local + Supabase Edge
    Functions, mais cela doit être revérifié sur le dépôt actuel.
-   SQLite peut rester le stockage local/cache/offline ; ne pas le
    supprimer avant migration validée.
-   Le projet comporte déjà des pages et fonctionnalités Athlète, Coach,
    Nutritionniste et Administrateur, ainsi que des fonctionnalités
    entraînement, nutrition, IMC, IA, analytics, 3D et social à des
    degrés divers.
-   Le propriétaire veut préserver le travail existant, terminer les
    fonctionnalités incomplètes et ajouter les nouvelles par phases.

## RÈGLES ABSOLUES

1.  **Ne reconstruis jamais le projet depuis zéro.**
2.  **Ne modifie aucun fichier pendant la Phase 0.**
3.  Ne supprime pas de fonctionnalité, route, rôle, modèle, table, asset
    ou dépendance avant d'avoir prouvé qu'elle est inutilisée et obtenu
    une validation.
4.  Ne considère pas les anciens rapports comme preuve de l'état actuel
    : vérifie le code et exécute les commandes.
5.  Ne prétends jamais qu'une fonctionnalité, un test, une migration,
    une source ou un paiement est opérationnel sans preuve.
6.  Aucune donnée fictive en production. Distingue explicitement
    `observed`, `estimated`, `predicted`, `demo`.
7.  Aucun secret dans le code client, Git, logs ou rapports. Ne copie
    jamais les valeurs de `.env` dans les rapports.
8.  Ne place jamais la clé MongoDB, les clés IA ou SMTP dans Flutter.
9.  Chaque endpoint vérifie l'utilisateur, le rôle, la propriété de la
    ressource et le consentement applicable.
10. Chaque phase se termine par un rapport. Arrête-toi et attends une
    approbation explicite avant la phase suivante.
11. Crée une branche Git par phase et des commits petits et réversibles.
12. Vérifie la compatibilité des packages avec les versions réelles
    Flutter/Dart/Python avant installation.
13. Les données nutritionnelles viennent de sources versionnées ; le LLM
    ne calcule pas les calories.
14. Le LLM ne calcule pas l'IMC, les angles articulaires, les
    répétitions ou les métriques déterministes.
15. Une image statique n'est pas une scène 3D ; un score estimé n'est
    pas une mesure médicale.
16. Ne fais aucun scraping de vidéos ou d'images protégées sans licence.
17. Ne déclenche aucun paiement réel pendant le développement ou sans
    consentement explicite.
18. Ne lance pas automatiquement plusieurs phases à la suite. La
    validation du propriétaire est obligatoire.

## PHASE 0 --- AUDIT COMPLET EN LECTURE SEULE (COMMENCER ICI ET UNIQUEMENT ICI)

### A. Lire les documents

Lis intégralement : - `SPORT_ENERGY_MASTER_SPEC.md` - les autres
fichiers `.md` fournis dans le dépôt ; - `README.md`, guides, rapports
d'audit, matrice de préservation, documents IA, Computer Vision, 3D et
Analytics.

Identifie les contradictions et versions obsolètes. Le cahier des
charges maître est la cible produit, mais le code actuel est la vérité
de l'implémentation.

### B. Cartographier le dépôt

Inspecte : - `pubspec.yaml`, Flutter/Dart, Android/iOS manifests ; -
toutes les routes, pages, providers, services, modèles et widgets ; -
SQLite : versions, tables, migrations, index et relations ; - Supabase :
tables, Edge Functions, auth, policies et secrets référencés ; -
présence réelle de FastAPI, `requirements.txt`/`pyproject.toml`, routers
et tests ; - configuration MongoDB sans afficher les secrets ; - assets,
modèles GLB, vidéos, datasets, fichiers bruts et traités ; - tests et
scripts CI/CD.

### C. Vérifier les fonctionnalités une par une

Construis `FEATURE_STATUS_MATRIX.md` avec : - fonctionnalité ; - rôle
; - fichiers ; - route ; - source de données ; - état : `working`,
`partial`, `demo`, `broken`, `missing`, `orphaned`, `not_verified` ; -
preuve ; - tests ; - risques de régression ; - prochaine action.

Inspecte toutes les pages et boutons. Recherche les TODO, mocks, valeurs
codées en dur, URLs vides, actions sans callback, formulaires non
persistés et routes orphelines.

### D. Vérifier la qualité réelle

Exécute les commandes adaptées à ce dépôt, par exemple : -
`flutter --version` - `dart --version` - `flutter pub get` uniquement si
sans effet destructif et nécessaire à l'analyse - `flutter analyze` -
`flutter test` - build debug Android si l'environnement le permet -
`python --version` - tests backend si FastAPI existe - vérification
statique des secrets et dépendances.

Consigne les commandes et sorties réelles. Si une commande ne peut pas
s'exécuter, explique pourquoi. Ne transforme pas un ancien résultat en
résultat actuel.

### E. Données et sources externes

Inspecte les datasets existants avant tout téléchargement : -
`ciqual_2025.xlsx` - `free_exercise_db.json` - `wger_*.json` -
catalogues `data/processed` - datasets vidéos et assets 3D.

Vérifie les sources de la spécification : Qualcomm QEVD, Mendeley
dataset, MediaPipe, ANSES-CIQUAL, USDA FoodData Central, Open Food
Facts, documentation Flutter video_player, MongoDB PyMongo Async, Health
Connect, HealthKit, RevenueCat et n8n.

Pour chaque source, consigne version, date d'accès, licence,
attribution, usage commercial, redistribution et limites. N'accepte pas
une licence sur la base d'un nom de dataset uniquement.

### F. Sécurité et architecture

Audite : - secrets potentiellement exposés et historique Git ; - auth et
refresh tokens ; - contrôle d'accès RBAC/ownership ; - CORS, rate
limiting, validation, logs ; - données santé et consentements ; -
permissions caméra ; - chiffrement, sauvegardes et suppression ; -
paiement simulé et user IDs hardcodés ; - dépendances vulnérables ou
obsolètes.

Prépare `MIGRATION_GAP_ANALYSIS.md` pour passer de la réalité existante
à Flutter + FastAPI + MongoDB Atlas. Inclure mapping SQLite/Supabase
vers MongoDB, stratégie d'export/import, sauvegarde, vérification de
comptage, checksums, rollback et coexistence temporaire. Ne lance aucune
migration pendant la Phase 0.

### G. Livrables Phase 0

Créer uniquement les rapports documentaires : -
`AUDIT_CURRENT_STATE.md` - `FEATURE_STATUS_MATRIX.md` -
`DATA_INVENTORY.md` - `SECURITY_AUDIT.md` -
`MIGRATION_GAP_ANALYSIS.md` - `DATA_SOURCE_REGISTER.md` -
`PHASE_0_SUMMARY.md`

Aucun code, aucune dépendance, aucun asset, aucune base et aucune
configuration ne doivent être modifiés.

À la fin, présente : 1. résumé exécutif ; 2. P0/P1/P2/P3 ; 3.
architecture réelle et cible ; 4. matrice des fonctionnalités ; 5.
datasets déjà disponibles ; 6. sources réelles et restrictions ; 7.
risques de migration ; 8. décisions requises du propriétaire.

**ARRÊTE-TOI. Attends l'approbation explicite avant Phase 1.**

------------------------------------------------------------------------

## PHASES SUIVANTES --- NE PAS LES EXÉCUTER AVANT APPROBATION

Après validation, exécuter une seule phase à la fois conformément à
`SPORT_ENERGY_MASTER_SPEC.md` :

-   Phase 1 : recherche, vérification et préparation des données
    réelles.
-   Phase 2 : FastAPI + MongoDB et migration contrôlée.
-   Phase 3 : profil intelligent, mesures, objectifs et programmes.
-   Phase 4 : nutrition et plans de repas sourcés.
-   Phase 5 : vidéos et anatomie 3D.
-   Phase 6 : Computer Vision MVP sur squat et curl.
-   Phase 7 : AI Coach / RAG personnalisé et sécurisé.
-   Phase 8 : ML longitudinal de progression à 6/12 mois, avec
    incertitude.
-   Phase 9 : planning, absences, SSE, push, SMTP et orchestration n8n.
-   Phase 10 : analytics et historiques par rôle.
-   Phase 11 : compétitions et professionnels.
-   Phase 12 : Freemium, Premium et paiement sandbox puis production.
-   Phase 13 : stabilisation, sécurité, tests, performance et release.

## FORMAT DU RAPPORT DE FIN DE PHASE

Pour chaque phase : - objectifs et périmètre ; - fichiers lus / créés /
modifiés ; - décisions techniques et justifications ; - données et
sources utilisées ; - tests exécutés avec commandes et résultats bruts
; - fonctionnalités terminées / partielles / bloquées ; - risques et
régressions possibles ; - limites connues ; - captures si UI concernée
; - plan de rollback ; - approbations requises.

Ne dis jamais « terminé » si les critères d'acceptation ne sont pas
prouvés. Commence maintenant par la Phase 0 en lecture seule.
