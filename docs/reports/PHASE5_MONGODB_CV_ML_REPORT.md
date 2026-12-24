# Phase 5 — Backend MongoDB, Publications, CV/ML et 3D

## 1. Base de données unique : MongoDB Atlas

- Base `sport_energy`, accès via l'API Express `server/` (JWT Bearer, bcrypt).
- Collections seedées : `users` (admin), `exercises` (958), `foods` (3554 :
  3484 CIQUAL + 70 plats curatés), `videos` (120 clips wger), `feature_content`
  (1035 documents : 958 fiches exercices, 7 catégories accueil, 70 plats).
- Endpoints : santé (`/api/health` avec compte des collections, config IA et
  résumé ML), exercices, vidéos, contenus, aliments, auth (inscription, connexion,
  mot de passe oublié/réinitialisation/mise à jour), utilisateurs admin,
  publications (feed, création, likes, commentaires, suppression), séances,
  repas, eau, IA (RAG local ou OpenRouter), nutrition CIQUAL/recherche/code-barres,
  analyse photo de repas, et `GET /api/ml/report`.
- Supabase et ses scripts/tests ont été supprimés ; Flutter passe par
  `MongoApiService` (URL configurable via `MONGO_API_URL`).
- Tests de fumée API : **26/26 réussis** (`npm run smoke`).
- Sécurité : secrets uniquement dans `server/.env` (ignoré par Git), clé
  OpenRouter côté serveur uniquement, garde-fou sécurité sur `/api/ai/ask`,
  HTTP local autorisé uniquement en debug Android / réseau local iOS.

## 2. Publications

- Modèles `Publication`, `PublicationComment`, service HTTP et page
  `PublicationsPage` : composer (2000 caractères, 5 tags max), likes,
  commentaires développables, suppression (auteur/admin), pull-to-refresh.
- Accessible depuis l'accueil (`AppRoutes.publications`).

## 3. Dataset vidéos et Computer Vision / ML

- 120 clips wger (CC-BY-SA 4, attribution conservée), 92 exercices, splits
  groupés par exercice : train 74 clips / 64 exercices, val 24/14, test 22/14.
- Extraction MediaPipe PoseLandmarker lite + OpenCV : 120/120 clips traités,
  24 images échantillonnées par clip, 72 features (angles articulaires, cinématique,
  ratios, énergie de mouvement, visibilité).
- Entraînement scikit-learn comparant régression logistique, forêt aléatoire,
  extra trees et SVM RBF ; sélection sur validation.
- Modèle retenu : **Random Forest**. Test clips : accuracy 36,4 %, macro-F1 35,4 %.
  Test exercices (probabilités agrégées) : accuracy 35,7 %, macro-F1 34,2 %.
  Baseline mouvement seul : accuracy clips 59,1 %, macro-F1 37,4 %.
- Détecteur heuristique de répétitions (squat/curl) : POC sur 23 clips, 14 clips
  avec au moins une répétition estimée.
- Limites : petit dataset, labels issus des métadonnées wger (bruités), pas de
  vérité terrain pour les répétitions, pose 2D sensible à l'occlusion. Les métriques
  sont indicatives.
- Artefacts : `data/processed/cv_pose_features.json`,
  `data/processed/ml_report.json`, `data/processed/models/exercise_classifier.joblib`.
- Inférence : `python scripts/data_pipeline/predict_video.py <video.mp4>`.
- Le backend expose le résumé ML dans `/api/health` et le rapport complet dans
  `/api/ml/report` ; la page admin « Statut Backend & IA » l'affiche.

## 4. Three.js 3D et animations

- Le viewer 3D WebGL (`SportThreeJsViewer`) dispose d'un bouton **Démo 3D**
  cyclant squat, curl et développé : animation procédurale du corps et des
  muscles concernés, surbrillance pulsée, caméra Face/Dos/Reset, fallback canvas
  si WebView/WebGL indisponible.

## 5. Vérifications

- `flutter analyze` : aucun problème.
- `flutter test` : 135 tests réussis.
- `npm run smoke` : 26/26 réussis.
