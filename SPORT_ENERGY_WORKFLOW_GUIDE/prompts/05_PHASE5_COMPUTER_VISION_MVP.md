# PROMPT — PHASE 5 : COMPUTER VISION MVP

Précondition : datasets et droits CV validés ; environnement ML approuvé.

Commence par un POC isolé, pas par l'intégration globale.
1. Évaluer MediaPipe Pose Landmarker : https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker
2. Inspecter annotations et diversité du dataset Mendeley acquis.
3. Choisir deux exercices uniquement : squat puis curl biceps.
4. Définir split train/validation/test sans fuite de participants.
5. Mesurer qualité des landmarks, classification, comptage et feedback.
6. Distinguer pose estimation, classification d'exercice, rep counting et form assessment : tâches différentes.
7. N'émettre un feedback que sur des critères mesurés et validés ; afficher incertitude et limites.
8. Ajouter mode manuel/sans caméra.
9. Tester angles, éclairage, occlusion, vêtements, morphologies et appareils.
10. Présenter métriques, confusion matrix, erreurs, latence, taille modèle et limites.

Ne prétends pas détecter la fatigue ou prévenir les blessures. Ne donne pas de conseil médical. N'entraîne pas avec des médias dont les droits ne permettent pas cet usage. Pas d'intégration production avant validation du POC. Arrête-toi.
