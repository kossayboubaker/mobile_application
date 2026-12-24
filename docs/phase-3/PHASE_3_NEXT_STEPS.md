# PHASE 3 — Prochaines étapes (après validation propriétaire)

**Statut** : Phase 3 clôturée documentairement le 2026-12-24.
**⚠️ La Phase 4 n'est pas commencée.** Conformément à la règle n° 10, aucune action de Phase 4
ne sera engagée sans approbation explicite du propriétaire.

## 1. Actions préalables recommandées (hors Phase 4, à valider)

| Priorité | Action | Détail | Impact |
|---|---|---|---|
| P1 | **Sauvegarde Atlas** | `mongodump` de `sport_energy` ou export Atlas avant toute intervention | Réversibilité |
| P1 | **Provisionner les index Phase 3** | Exécuter les index de `PHASE_3_MONGODB_SCHEMA.md` § 7 (dont uniques `athlete_profiles.userId`, `{userId, source, sourceId}` partiel) | Performance + intégrité idempotente |
| P2 | **Décision bascule production Phase 2** | Express (:3000) reste API de référence ; FastAPI (:8000) porte les modules Phase 3. Une bascule éventuelle doit être décidée et planifiée séparément avec plan de rollback | Exploitation |
| P2 | **Débloquer le build APK release** | Bug lint du plugin tiers `camera_android_camerax` (`NoSuchMethodError: List.removeLast()` dans `CommentDetector`) — mise à jour AGP/lint ou contournement encadré | Distribution |
| P3 | **Étendre la validation appareil** | Tester sur un second appareil / autre densité d'écran ; scénario hors-ligne (échec réseau) sur les pages Phase 3 | Robustesse |
| P3 | **Brancher un flux caméra/appareil réel** | Les champs `source`, `deviceId`, `validationStatus` sont prêts ; intégrer la confirmation utilisateur avant enregistrement | Étape 2 complète |

## 2. Phase 4 — pistes proposées (à arbitrer par le propriétaire)

Aucun périmètre Phase 4 n'est défini à ce stade. Pistes naturelles, dans l'ordre de valeur/risque :

### Piste A — Expérience athlète & coaching (sans IA générative)
- Tableau de bord coach : lecture des profils partagés (`shareWithCoach: true`), vue agrégée
  des objectifs/activités autorisés.
- Rappels/notifications (séances, pesée, échéance d'objectif) à partir des données réelles.
- Export PDF/partage du bilan athlète.
- Complétion guidée du profil (utiliser `profileCompleteness` pour cibler les champs manquants).

**Prérequis** : arbitrage de confidentialité (partage Coach limité au profil aujourd'hui — décider
si les objectifs/activités peuvent aussi être partagés explicitement).

### Piste B — Modules IA réels (une fois les données d'entraînement/évaluation disponibles)
Chaque service doit passer de `not_integrated` à `integrated` uniquement après validation
scientifique et éthique. Interfaces existantes : `backend/app/services/ai_interfaces.py`,
`GET /api/athlete/ai/capabilities`.

| Service | `requiredData` (contrat) | `expectedOutputs` (contrat) | `evaluationData` (contrat) |
|---|---|---|---|
| `ai_fitness_recommendation` — Recommandation sportive IA | `athlete_profiles` (niveau, expérience, disponibilité, équipement, blessures) ; `fitness_goals` actifs ; `athlete_activity_history` + `sessions` ; catalogue `exercises` ; `athlete_assessments` | Programme hebdomadaire structuré ; séances (exercices, séries, répétitions, repos) ; charge progressive et adaptations ; justification + confiance | Profils simulés/réels anonymisés ; retours d'experts coach ; adhérence et progression |
| `ai_nutrition_recommendation` — Recommandation nutritionnelle IA | `athlete_profiles` (préférences, restrictions, poids, taille) ; `fitness_goals` ; `meal_logs`, `foods`, `water_tracking` ; `athlete_activity_history` ; données médicales autorisées explicites | Cible énergétique et macros ; plan/suggestions de repas compatibles ; alertes restrictions/carences ; avertissement non-substitution à un avis médical | Validation par nutritionniste diplômé ; conformité aux recommandations officielles ; suivi composition corporelle |
| `computer_vision_assessment` — Vision par ordinateur | Specs CV existantes (`data/processed/cv_exercise_specs.json`, MediaPipe/MoveNet) ; images/vidéos consenties ; référentiel de calibration ; jeu annoté par professionnels | Points articulaires et angles ; retours posture/qualité d'exécution ; estimation labellisée « estimation » avec incertitude ; confirmation utilisateur avant enregistrement en mesure | Jeu de validation annoté (précision, rappel, erreur angulaire) ; tests inter-sujets/conditions ; comparaison à des mesures de référence |
| `predictive_ml` — Analyse prédictive ML | Historique longitudinal `body_measurements` (plusieurs mois) ; `athlete_activity_history` et `sessions` ; `fitness_goals` + progression ; données démographiques du profil ; rapport ML existant `data/processed/ml_report.json` | Trajectoire probable poids/objectif avec intervalle de confiance ; probabilité d'assiduité hebdomadaire ; signaux faibles à revue humaine | Découpage temporel train/validation/test sans fuite ; MAE/RMSE et calibration ; étude de biais et explicabilité |
| `ai_coach` — Coach IA conversationnel | Profil, mesures, objectifs, classification et historique réels ; recommandations validées fitness/nutrition ; garde-fous médicaux et détection de risque ; journal des requêtes et consentement | Réponses explicatives citant les données utilisées ; actions proposées avec confirmation ; refus explicite hors périmètre médical | Jeu d'évaluation sécurité (refus, hallucinations, incitations dangereuses) ; revue humaine et traçabilité des sources ; taux d'erreur factuelle |

**Garde-fous non négociables pour toute intégration IA** (rappel des règles existantes) :
- Les calculs déterministes (IMC, évaluation d'objectif, classification) ne sont **jamais**
  délégués à un LLM.
- Aucune donnée de santé n'est envoyée à un tiers sans consentement explicite ; clés API
  strictement côté serveur (jamais dans l'app ni dans Git).
- Toute sortie IA est étiquetée comme telle, avec ses sources/incertitudes, et ne remplace pas
  un avis médical.
- Un service reste `not_integrated` tant qu'un modèle réel n'est pas évalué et validé.

### Piste C — Industrialisation
- Tests de charge / volumes réels sur les endpoints Phase 3 (pagination, séries, summary).
- Observabilité (métriques latence/erreurs) et sauvegardes planifiées Atlas.
- CI : automatiser `pytest`, `flutter analyze`, `flutter test`, `npm run smoke/security:test/refresh:test`.

## 3. Questions à trancher avant de démarrer la Phase 4

1. **Périmètre** : Piste A (expérience/coach), Piste B (un des services IA), Piste C
   (industrialisation), ou une combinaison ? Dans quel ordre ?
2. **Confidentialité coach** : faut-il étendre le partage explicite au-delà du profil
   (objectifs, activité) ?
3. **Bascule production** : Express reste-t-il l'API de référence pour les modules existants,
   ou planifie-t-on la bascule FastAPI (avec plan de rollback) ?
4. **Données d'entraînement/évaluation** disponibles pour un service IA donné (jeu annoté,
   validation expert) ?
5. **Build release Android** : comment traiter le bug de lint `camera_android_camerax`
   (mise à jour de dépendances ou exception documentée) ?

## 4. Repères pour reprendre le travail

- **Branche Phase 3** : `phase/3-smart-athlete-profile`
- **Commits clés** :
  - `2b2687d` — audit, modèle de données, plan (Étape 0)
  - `11ca997` — backend FastAPI Phase 3 (étapes 1–4, 6, 7)
  - `99cd077` — UI Flutter Phase 3 (étapes 1–3, 5)
  - `a4ef52d` — correctifs de stabilisation dashboard/objectifs/profil
  - commit de documentation Étape 9 (ce lot)
- **Commandes de validation** :
  ```bash
  python -m pytest backend/tests -q
  flutter analyze
  flutter test
  cd server && npm run smoke && npm run security:test && npm run refresh:test
  ```
- **Fichiers de référence** : `PHASE_3_REPORT.md`, `PHASE_3_API_DOCUMENTATION.md`,
  `PHASE_3_MONGODB_SCHEMA.md`, `PHASE_3_TEST_REPORT.md`, `PHASE_3_DATA_MODEL.md`,
  `PHASE_3_AUDIT.md`, `PHASE_3_IMPLEMENTATION_PLAN.md`.
- **À ne jamais committer** : `PROMPT_IDE_SPORT_ENERGY.md`, `SPORT_ENERGY_MASTER_SPEC.md`,
  `server/.env` et tout fichier contenant des secrets.

**En attente de votre approbation pour toute suite (Phase 4).**
