# ADR-002 — Protection, sauvegarde et effacement des données locales

- **Statut :** plan de préparation demandé ; décision technique et politique requise avant implémentation
- **Périmètre :** base SQLite locale Sport Energy et données personnelles/de santé associées

## Constat

L'application utilise SQLite (`sqflite`, `sqflite_common_ffi` et `sqflite_common_ffi_web`) et conserve notamment des comptes, mesures corporelles, rapports de douleur, retours RPE, affectations et notes. La base locale n'est pas chiffrée par les changements de la Phase 1. Les plateformes cibles doivent être confirmées : le chiffrement natif SQLite ne peut pas être présumé compatible avec les variantes FFI et Web.

La suppression actuelle d'un utilisateur ne supprime que la ligne `users`. Les tables contenant des données associées doivent être inventoriées complètement et la politique d'effacement doit être définie avant toute modification destructive.

## Options de chiffrement

| Option | Protection | Compatibilité / limites |
|---|---|---|
| Chiffrement SQLite complet (candidat SQLCipher) | Protège le fichier de base au repos lorsqu'il est fermé ; les requêtes continuent de fonctionner via SQLite | Exige un pilote/plugin compatible par plateforme, une clé conservée dans le stockage sécurisé de l'OS et un plan de rotation/récupération. Compatibilité à valider pour Android, iOS, Windows, macOS, Linux et Web. |
| Chiffrement applicatif de colonnes | Peut protéger certains champs au repos et offrir une compatibilité plus souple | Requiert des changements transversaux aux modèles, requêtes, index et migrations ; laisse schéma et champs non sélectionnés lisibles. |
| Clé dans le coffre sécurisé sans chiffrement DB | Protège le secret de chiffrement lui-même | Ne chiffre pas le fichier SQLite ; insuffisant seul. |

**Orientation de travail :** valider d'abord une solution de chiffrement complet pour les plateformes mobiles/desktop effectivement distribuées. Ne pas adopter un plugin ni modifier les dépendances avant un prototype de compatibilité couvrant chaque cible. Si Web est une cible, définir séparément le stockage et le chiffrement adaptés au navigateur plutôt que de présumer que SQLCipher y fonctionne.

## Sauvegarde et migration sans perte

1. Inventorier schémas et volumes de toutes les tables, versions SQLite v1 à v8 et plateformes utilisées.
2. Choisir le chiffrement et la gestion de clé par plateforme. La clé doit être générée aléatoirement et gardée dans le coffre sécurisé de la plateforme ; définir explicitement les conséquences d'une perte de clé et le mécanisme de récupération autorisé.
3. Créer une sauvegarde cohérente de la base fermée ou via une API de sauvegarde SQLite appropriée. Ne pas copier une base active sans traiter WAL/journal.
4. Chiffrer et vérifier la sauvegarde avant de la stocker dans un emplacement protégé, exclu de Git et avec accès limité. Calculer un checksum et tester une restauration sur copie.
5. Migrer une copie : lire l'ancienne base, créer une nouvelle base chiffrée, copier toutes les lignes et métadonnées, puis vérifier `PRAGMA integrity_check`, les nombres de lignes par table, les clés/relations et l'accès fonctionnel.
6. Après validation, fermer les connexions et basculer vers le nouveau fichier de façon atomique lorsque la plateforme le permet. Conserver un mécanisme de reprise explicite en cas de manque d'espace, arrêt de l'application, corruption ou clé invalide.
7. Demander une confirmation utilisateur si la migration présente un risque réel de perte, journaliser uniquement l'état et les erreurs non sensibles, et ne jamais envoyer la base ou les clés à un service externe.
8. Supprimer l'ancienne copie en clair seulement après validation et approbation. La suppression physique garantie n'est pas assurée sur les supports flash ; s'appuyer aussi sur le chiffrement du stockage de l'appareil et documenter cette limite.

## Politique d'export et d'effacement à définir

Avant le développement, décider :

- quelles données sont exportables et sous quel format ;
- le consentement et l'information nécessaires pour les données de santé ;
- les délais de conservation et éventuelles obligations légales ;
- si une demande d'effacement est immédiate ou soumise à une rétention légale documentée ;
- le traitement des copies de sauvegarde, des données synchronisées vers Supabase/API et des notes partagées ;
- qui peut lancer une suppression administrative et comment empêcher l'effacement d'un autre compte.

Après approbation, une suppression complète devra inventorier les tables par identifiant utilisateur, effacer de façon cohérente les données personnelles directes et liées, purger les éventuelles copies serveur selon leurs règles de rétention, et tester que les références restantes sont traitées. Un export demandé devra être authentifié, limité à l'utilisateur concerné et testé contre les fuites entre comptes.

## Tests obligatoires avant déploiement

- bases représentatives issues de chaque version historique prise en charge ;
- données manquantes, grande base et espace disque insuffisant ;
- interruption à chaque étape, fichier corrompu et clé absente/invalide ;
- comparaison des comptes de lignes, intégrité SQLite et liens associés ;
- restauration d'une sauvegarde chiffrée ;
- effacement/export sur un compte avec données dans chaque table et vérification qu'un autre compte reste intact ;
- tests ciblés sur chaque plateforme distribuée.

## Décisions encore requises

1. Plateformes à prendre en charge et éventuel besoin Web.
2. Choix de la solution de chiffrement et de récupération de clé.
3. Politique de consentement, export, rétention et suppression, y compris les données partagées/synchronisées.
4. Approbation d'une sauvegarde et d'une migration de test, séparément de toute migration de production.

**Aucune sauvegarde, suppression, modification de dépendance ou migration de base n'a été effectuée dans le cadre de cet ADR.**
