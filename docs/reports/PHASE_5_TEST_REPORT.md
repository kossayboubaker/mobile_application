# Phase 5 — Rapport de tests et validation

Date : 24/12/2026 — Appareil : Infinix HOT 20 (Android, 720×1640, densité 320 dpi).

## 1. Résultats automatisés

| Vérification | Commande | Résultat |
| --- | --- | --- |
| Analyse statique Flutter | `flutter analyze` | **0 issue** |
| Tests Flutter | `flutter test` | **170 passed** |
| Tests backend FastAPI (complets) | `python -m pytest -q` (dans `backend/`) | **64 passed**, 11 avertissements (FutureWarning Keras/TF) |
| Tests API CV | `python -m pytest tests/test_cv_api.py -q` | **10 passed** |
| Build Android debug | `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:8000` | **APK construit** |

Avertissements backend : uniquement des `FutureWarning` de dépendances (Keras/TensorFlow),
aucun échec.

## 2. Tests unitaires et widgets ajoutés / renforcés

### Dart — moteur et spécifications (`test/services/pose_analysis_test.dart`)
- Mappage des 6 exercices (Squat, Pompes, Développé épaules, Fentes, Planche,
  Curls marteau/Squat machine Smith) et non-mappage de `Ball Leg Curl`.
- Cycle squat calibré complet compté une fois ; plage partielle rejetée.
- Trames à confiance insuffisante ignorées (0 trame valide, 0 répétition).
- Cycle curl complet, moyenne de confiance, remise à zéro de session.
- Calcul d'angle droit sur 3 points.
- Pompes : répétition comptée, amplitude > 70°, qualité ≥ 85, aucune erreur.
- Aucune qualité fabriquée sans répétition complète ; erreur
  `amplitude_insuffisante` présente.
- Planche : maintien cumulé uniquement sur trames alignées et valides ; mauvais
  alignement → maintien 0, qualité nulle, erreur `alignement_hanches`.
- Développé épaules : compensation lombaire détectée via points articulaires ;
  fentes : tronc incliné détecté.

### Dart — analytique (`test/services/pose_cv_analytics_test.dart`)
- Parsing des lignes (métriques JSON, erreurs valides/invalides, lignes rejetées).
- Séances manuelles : amplitude et qualité nulles conservées.
- Séparation période courante / précédente, deltas (répétitions +112,5 %,
  qualité +50 %, amplitude +14,3 %), distribution d'erreurs limitée à la période
  courante.
- Période « Tout » sans période précédente ; aucune métrique inventée sans données.

### Dart — anatomie (`test/services/cv_anatomy_data_test.dart`)
- 10 groupes uniques avec nom, explication et nœuds GLB non vides.
- Les 6 exercices CV référencent des groupes connus et des couleurs valides.
- Correspondances anciens noms FR ; GLB présent, > 1 000 octets, en-tête `glTF`.

### Dart — pages (`test/widgets/pose_analysis_page_test.dart`, `test/widgets/cv_analytics_page_test.dart`, `test/widgets/anatomy_3d_test.dart`)
- Parcours consentement, comptage manuel (+/-), annulation, sauvegarde.
- Statistiques CV : état vide honnête, état peuplé (KPI, graphiques, tableau de
  détail, mention `(manuel)`), état d'erreur avec « Réessayer ».
- Anatomie 3D : rendu et interactions de base.

### Python — API CV (`backend/tests/test_cv_api.py`)
- Authentification obligatoire sur les routes CV.
- Liste des exercices et anatomie (10 groupes, rôles par exercice).
- Analyse de séquence : comptage, erreurs, qualité conditionnelle ; validation
  d'entrées (cadence, trames, exercice inconnu).
- Analyse vidéo : validation d'extension et de taille, comportement 503 si runtime
  absent, disponible avec MediaPipe dans cet environnement.
- Sessions : création, lecture, liste, suppression, isolation entre utilisateurs,
  analytique par période.

## 3. Validation manuelle sur appareil physique

Réalisée avec l'APK debug reconstruit après les correctifs de mise en page :

1. **Anatomie 3D** : chargement du modèle GLB dans la WebView (« MODÈLE 3D GLB •
   GLTF 2.0 »), rotation/zoom, Face/Dos/Reset, coloration par exercice (Squat,
   Curl, etc.), animation « Mouvement », sélection d'un muscle avec explication et
   rôle (« Stabilisateur »).
2. **Vidéo exercice** : recherche « marteau » → « Curls marteau » (vidéo wger 10 s,
   crédits affichés), lecture, pause, repères textuels, plein écran paysage, retour
   portrait en conservant l'état.
3. **Fiche exercice** : section « Erreurs fréquentes » et bouton « Analyser avec la
   caméra (IA) » présents pour Curls marteau.
4. **Coach temps réel** : consentement, caméra arrière, calibration, squelette,
   amplitude/angle détectés (39°, 177°, 126° / 141° selon les essais), messages
   « Repères articulaires mal visibles » et erreurs techniques, arrêt immédiat.
5. **Résumé et persistance locale** : résumé sans score de qualité lorsqu'aucune
   répétition n'est complète ; sauvegarde caméra → « Séance enregistrée et
   synchronisée avec l'historique CV. » ; `POST /api/athlete/cv/sessions` → **201
   Created** dans les logs FastAPI ; comptage manuel +5 → « Séance enregistrée sur
   cet appareil. » ; historique récent listant les deux séances.
6. **Statistiques CV** : état vide initial, puis état peuplé (2 séances,
   5 répétitions, amplitude moyenne 177,2°, graphique d'amplitude, donut d'erreurs,
   heatmap, comparaison de périodes, tableau de détail avec mention « (manuel) »).
7. **Mise en page 360 dp** : dépassements `RIGHT OVERFLOWED BY 12 PIXELS` (ligne
   phase/angle) et `BOTTOM OVERFLOWED BY 8.4 PIXELS` (cartes KPI) corrigés et
   vérifiés sur l'appareil après reconstruction.

## 4. Limites de validation (honnêteté)

- **Pas de métriques Précision / Rappel / F1** sur mouvements réels : aucun dataset
  annoté de répétitions sous licence compatible n'est disponible ; les tests de
  comptage utilisent des séries synthétiques déterministes.
- **Validation caméra limitée** : un seul appareil, une seule morphologie et un
  environnement d'éclairage domestique ; plusieurs angles/éclairages/morphologies
  restent à évaluer.
- **Aucun cycle complet de répétition filmé de bout en bout** n'a été validé en
  conditions réelles lors de cette session ; le comptage caméra repose sur les tests
  unitaires synthétiques et l'affichage temps réel constaté.
- **Latence / FPS** non instrumentés (pas de profilage dédié) ; le flux caméra a
  fonctionné de manière fluide à l'œil lors des essais.
- **Analyse vidéo serveur** testée via l'API automatisée ; pas de campagne de
  validation sur un corpus vidéo annoté.
- Les seuils d'angle sont des valeurs de départ de coaching, non cliniques.
