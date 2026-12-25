# Phase 5 — Prochaines étapes et écarts restants

Date : 24/12/2026 — En attente de validation avant toute nouvelle phase.

## 1. Écarts connus à traiter en priorité

1. **Validation quantitative du comptage** : constituer un petit corpus vidéo annoté
   (répétitions et erreurs) avec consentement, sous licence interne, pour mesurer
   Précision, Rappel, F1 et l'erreur de comptage par exercice. Aucun chiffre de ce
   type n'est revendiqué aujourd'hui.
2. **Validation multi-conditions** : au moins 2 appareils, 3 morphologies, plusieurs
   distances (2–3 m), éclairages et angles de caméra ; documenter les taux d'échec
   de calibration et les trames rejetées.
3. **Mesure de performance** : instrumenter le temps de traitement par trame, la
   latence d'affichage et le FPS sur le téléphone cible et un appareil bas de gamme.
4. **Vidéo serveur** : campagne de test sur plusieurs formats/taille et mesure du
   temps d'analyse ; vérifier le comportement sur machine sans MediaPipe (503).
5. **Repères textuels vidéo** : ils ne sont pas synchronisés avec la vidéo ; si
   nécessaire, prévoir un fichier de sous-titres ou des plages horaires validées.

## 2. Améliorations fonctionnelles proposées (non bloquantes)

- Coach temps réel : retour haptique et/ou sonore optionnel sur répétition comptée,
  aide visuelle au cadrage (silhouette cible), choix du côté analysé.
- Historique : file de synchronisation hors-ligne pour les séances caméra avec
  reprise et déduplication ; export CSV/PDF de l'historique CV.
- Analytique : filtre par exercice, vue comparée de deux périodes, heatmap par
  intensité (répétitions) et plus seulement par présence.
- Anatomie 3D : enrichissement du modèle (plus de groupes/détails), modes
  d'explication par exercice et liens directs vers les fiches d'exercices.
- Vidéos : audit systématique des licences de tous les médias affichés, titre et
  description localisés, mode données réduites.
- Accessibilité : tailles de texte dynamiques et contrastes renforcés sur les
  graphiques.

## 3. Gouvernance et sécurité (rappel)

- Express (:3000) reste en place tant qu'aucune validation explicite de coupure
  n'est donnée ; aucune double écriture non contrôlée.
- Aucune donnée vidéo/analyse n'est rendue publique sans autorisation.
- Aucun secret dans Git ; la collection `cv_sessions` reste privée par utilisateur.
- Les fichiers non suivis `PROMPT_IDE_SPORT_ENERGY.md` et
  `SPORT_ENERGY_MASTER_SPEC.md` ne doivent pas être commités.
- Aucun passage en production sans validation.

## 4. Phase 4 (IA Fitness & Nutrition avancée)

Toujours différée conformément au prompt maître. Elle ne doit pas démarrer avant
approbation explicite.

## 5. Décision attendue

Le présent lot clôt la Phase 5 côté implémentation et validation fonctionnelle.
Merci de confirmer la validation (ou de lister les ajustements souhaités) avant de
lancer la phase suivante.
