# SPORT ENERGY — État des fonctions IA / ML / Vision (Computer Vision)

> Document d'honnêteté technique. Il décrit, pour chaque fonction liée à l'IA,
> ce qui est **réellement implémenté** et ce qui dépend d'une configuration
> externe. Aucune fonction n'est déclarée opérationnelle si elle repose sur des
> données fictives présentées comme réelles.

## 1. Coach / assistant IA (`/api/ai/ask-gym`)

- **Backend** : `backend/app/services/ai_service.py` → `ask_gym()`.
- **Fonctionnement réel** : recherche par mots-clés dans deux sources vérifiées
  (catalogue d'exercices MongoDB + table **CIQUAL 2025**), puis :
  - si `OPENROUTER_API_KEY` est configurée → appel LLM (OpenRouter) avec un
    prompt système encadré ; la réponse est **ancrée sur le contexte** retourné
    (RAG) ;
  - sinon → **réponse déterministe locale** construite uniquement à partir des
    sources trouvées (`model = "local-rag-deterministic"`), jamais de faits
    inventés ;
  - garde-fou médical : motifs de sécurité (douleur, blessure, grossesse,
    maladie…) → réponse de tri vers un professionnel de santé
    (`model = "safety-guardrail"`).
- **Statut** : **fonctionnel sans clé** (mode déterministe) ; **qualité accrue
  avec clé** LLM. Aucune donnée fictive.

## 2. Analyse IA des repas (`/api/ai/meal-analysis`)

- **Backend** : `ai_service.meal_photo_analysis()`.
- **Fonctionnement réel** : envoie la photo à un modèle **vision** (OpenRouter) ;
  le modèle renvoie uniquement des **aliments identifiés** (nom, alternatives,
  plage de portion, confiance visuelle). **Aucune valeur calorique n'est produite
  par le modèle** : les calories sont calculées ensuite à partir de CIQUAL
  (`/api/nutrition/*`).
- **Sans clé** : renvoie un **`503` explicite** (« service de vision non
  configuré ») — la saisie manuelle reste disponible côté app. **Aucune analyse
  inventée** n'est renvoyée.
- **Flutter** : `lib/services/meal_analysis_service.dart` (appel HTTP réel,
  validation taille ≤ 4 Mo, parsing strict, messages d'erreur explicites).
- **Statut** : **dépend de la clé vision** ; dégradation propre documentée.

## 3. Calculs nutritionnels (`/api/nutrition/search`, barcode)

- **Fonctionnement réel** : recherche **CIQUAL 2025** (source ANSES) et
  **Open Food Facts** (code-barres). Réponses enregistrées, attribution incluse.
- **Statut** : **fonctionnel**, fondé sur des bases publiques réelles.

## 4. Computer Vision — analyse de mouvement (`/api/athlete/cv/*`)

- **Backend** : `backend/app/routers/athlete_cv.py` + `backend/app/cv/`
  (`pose_service`, `movement_analysis_service`, `exercise_recognition_service`,
  `video_analysis_service`, `anatomy_3d_service`, `history_service`).
- **Fonctionnement réel** :
  - `POST /athlete/cv/analyze` : reçoit une **séquence de trames** de landmarks
    (fournies par le client), calcule amplitude, tempo, erreurs par exercice à
    partir de seuils définis par `cv/specs.py`, et renvoie un résultat + une
    reconnaissance d'exercice ;
  - `POST /athlete/cv/analyze-video` : analyse un fichier vidéo **si** le service
    est disponible (`video_analysis_service.availability()`), sinon renvoie un
    **`503` explicite** ;
  - historisation des sessions (`/athlete/cv/sessions`, `/athlete/cv/analytics`,
    persistance MongoDB) ;
  - `anatomy_3d` : données anatomiques par exercice (utilisées par la carte
    musculaire 3D Flutter).
- **Méthode** : **règles géométriques sur landmarks** (pas d'inférence par un
  réseau de neurones embarqué, ce qui n'est pas revendiqué). Le champ `method`
  est exposé par l'API.
- **Flutter** : `lib/pages/workout/pose_analysis_page.dart`,
  `cv_analytics_page.dart`, `lib/widgets/common/sport_glb_anatomy_viewer.dart`.
- **Statut** : **fonctionnel** sur séquence de landmarks ; analyse vidéo soumise
  à la disponibilité serveur (dégradation `503` honnête).

## 5. Absence de modèles ML embarqués

- Aucun modèle `.tflite` / onnx n'est embarqué ni revendiqué.
- Les fonctions « IA » sont soit **RAG déterministe** (sans clé), soit
  **appels fournisseur** (avec clé), soit **algorithmes de règles CV**.
- Aucune métrique de performance de modèle n'est affichée faute de mesure réelle.

## 6. Configuration requise pour activer les fonctions à clé

| Fonction | Variable | Sans variable |
| --- | --- | --- |
| Coach IA | `OPENROUTER_API_KEY` | réponse déterministe locale (utilisable) |
| Analyse repas | `OPENROUTER_API_KEY` (+ `OPENROUTER_VISION_MODEL`) | `503` explicite, saisie manuelle |
| Analyse vidéo CV | dépendances serveur média | `503` explicite |

> Aucune clé n'est stockée dans le dépôt. Voir `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.
