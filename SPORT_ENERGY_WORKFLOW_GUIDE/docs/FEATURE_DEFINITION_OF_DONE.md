# SPORT ENERGY — FEATURE DEFINITION OF DONE

Une fonctionnalité ne peut être déclarée terminée que si tous les points applicables sont validés.

## 1. Fonction métier
- Besoin utilisateur décrit.
- Rôles autorisés confirmés.
- Cas nominal et cas limites définis.
- Règles métier explicites.
- Aucun comportement inventé.

## 2. Données
- Sources et provenance identifiées.
- Schéma validé.
- Données réelles ou jeu de test clairement étiqueté.
- Unités, fuseaux horaires, valeurs manquantes et doublons gérés.
- Historique/persistance vérifiés si nécessaires.
- Consentement et suppression des données traités pour les données personnelles.

## 3. Technique
- Respect de l'architecture existante.
- Pas de duplication de logique.
- Gestion des erreurs et timeouts.
- États loading, empty, error, success et offline si pertinents.
- Pas de secret côté client.
- Dépendances justifiées et compatibles.
- Logs sans données personnelles.

## 4. UX
- Écrans accessibles depuis la navigation existante.
- Boutons réellement fonctionnels.
- Permissions respectées.
- Aucune donnée factice en production.
- Responsive et accessible.

## 5. Tests et preuves
- Tests unitaires métier.
- Tests widget/UI.
- Tests d'intégration/API si concernés.
- Tests de migration si la base change.
- Non-régression des parcours existants.
- Sorties des commandes conservées.
- Tests non exécutés explicitement signalés.

## 6. Livraison
- Liste des fichiers modifiés.
- Captures si UI.
- Rapport de performance si pertinent.
- Limites connues.
- Plan de rollback.
- Approbation utilisateur avant phase suivante.
