# SPORT ENERGY — Extension 3D, vidéos, Computer Vision & IA
## Cahier des charges complémentaire et plan de recherche / implémentation
**Version : 2.0 — 2 décembre 2026**

Ce document complète le cahier des charges Sport Energy v1.0. Il ne remplace pas l'application existante et n'autorise pas une réécriture globale.

---

## 1. Objectif produit

Faire évoluer Sport Energy vers une application fitness premium, interactive et réellement intelligente, en conservant les fonctionnalités, rôles, navigation et données existants lorsqu'ils sont fonctionnels.

### Identité visuelle
- Thème Athletic Dark : noir / anthracite, accent vert lime, surfaces profondes, éclairages subtils.
- Objets 3D réels et manipulables lorsque cela apporte une valeur : anatomie musculaire, équipements, poses d'exercices, trophées et visuels de programmes.
- Affiches de campagne 3D intégrées comme contenu éditorial (Accueil, défis, programmes, conseils, campagnes saisonnières).
- Ne pas remplacer toute l'interface Flutter par des images. Les affiches sont des médias de contenu ; les écrans, données, cartes, formulaires et contrôles restent de vrais composants Flutter.
- Générer plusieurs affiches originales avec une charte cohérente. Ne pas afficher de texte généré illisible : privilégier les visuels sans texte puis superposer les titres et CTA en Flutter/CMS.

## 2. Catalogue d'exercices avec vidéos démonstratives

### Expérience utilisateur
Chaque exercice doit disposer, lorsque les droits et médias le permettent, de :
- vidéo démonstrative (streaming adaptatif si possible), vignette, durée et niveau ;
- muscles ciblés / secondaires, matériel, difficulté ;
- étapes d'exécution, respiration, erreurs fréquentes et consignes de sécurité ;
- lecture, pause, reprise, plein écran, vitesse 0.5x/0.75x/1x/1.25x/1.5x/2x, progression et reprise après interruption ;
- sous-titres ou instructions textuelles, alternatives accessibles ;
- possibilité de télécharger pour usage hors ligne uniquement si la licence et l'infrastructure l'autorisent.

### Architecture média
- Créer un modèle `ExerciseMedia` avec `exerciseId`, `provider`, `videoUrl`, `thumbnailUrl`, `duration`, `language`, `license`, `attribution`, `checksum`, `isOfflineAvailable`, `createdAt`, `updatedAt`.
- Ne jamais coder en dur une URL vidéo dans un widget.
- Utiliser un repository / service de catalogue, pagination, cache des métadonnées et CDN/stockage média contrôlé.
- Implémenter le lecteur avec le package Flutter `video_player` après vérification de la version réellement compatible avec le Flutter SDK du projet.
- Gérer explicitement états loading, erreur réseau, URL expirée, vidéo indisponible, retry, contrôleur `dispose`, orientation et cycle de vie.
- Une vidéo indisponible ne doit jamais être remplacée silencieusement par une fausse vidéo ou un bouton inactif. Afficher un état explicite et proposer les instructions écrites si elles existent.

### Recherche des données d'exercices
Sources à étudier :
1. Qualcomm Exercise Video Dataset (QEVD) : grand corpus de vidéos et annotations de coaching. Lire le Product License Agreement avant toute utilisation ; ne pas présumer que l'usage commercial est libre.
2. Jeux de données Mendeley « Multi-View Raw Video Dataset of Seven Fitness Exercises with Good/Bad Form Labels » : données multi-vues et étiquettes de posture, vérifier version, licence, consentements et conditions avant entraînement ou redistribution.
3. Dépôts communautaires d'exercices : utiles pour prototypage et métadonnées, mais auditer la provenance des vidéos/GIF, licences des médias et droits de redistribution individuellement.
4. Produire nos propres démonstrations avec coachs / modèles sous contrat de cession et autorisation explicite, solution la plus sûre pour un produit commercial.

Ne pas aspirer des vidéos YouTube, TikTok, Instagram ou des sites de fitness sans autorisation écrite/licence adaptée. Conserver un registre de provenance pour chaque asset.

## 3. 3D et affiches

### Objets 3D interactifs
Priorité aux cas d'usage utiles :
- anatomie humaine avec meshes musculaires séparés, sélection tactile, surbrillance et fiche du muscle ;
- animation de démonstration d'un mouvement uniquement si le modèle contient une animation exploitable ;
- équipement sportif et objets de programme ;
- visualisation de progression uniquement si les données réelles existent.

### Pipeline 3D
- Comparer les solutions Flutter réellement compatibles avec le SDK détecté dans le dépôt : `model_viewer_plus`, `flutter_3d_controller`, `flutter_scene`, rendu natif ou Three.js dans une WebView.
- Réaliser un prototype sur appareil Android réel et iOS si ciblé : GLB/glTF, sélection de mesh, caméra, zoom, rotation, FPS, mémoire, consommation et accessibilité.
- Si Three.js est retenu : `GLTFLoader`, `Raycaster`, bridge JavaScript/Flutter strictement typé, nettoyage des ressources, arrêt de l'animation et libération GPU.
- Modèles optimisés : géométrie/texture raisonnables, compression Draco ou Meshopt si supportée, textures adaptées, chargement paresseux, cache et fallback 2D clairement identifié.
- Ne pas déclarer un modèle « interactif » si l'utilisateur ne peut pas réellement le manipuler.
- Auditer les licences des modèles 3D, textures, animations et polices.

### Affiches / publications
Créer une bibliothèque de campagnes visuelles :
- lancement Sport Energy ;
- « Dépasse tes limites » ;
- coach IA en temps réel ;
- anatomie / muscle de la semaine ;
- défi 7 jours / 30 jours ;
- nutrition tunisienne équilibrée ;
- Ramadan Training Mode ;
- récupération et sommeil ;
- programmes débutant / intermédiaire / avancé.

Chaque affiche est un asset média avec `title`, `description`, `imageUrl`, `campaignType`, `language`, `targetRole`, `publishedAt`, `expiresAt`, `ctaRoute`, `license`, `altText`. Les CTA doivent pointer vers une vraie route existante et testée. Les campagnes expirées ou sans route ne doivent pas afficher de bouton.

## 4. Profil intelligent : poids, taille, IMC et mesures

### Sources de mesure
- Poids : saisie utilisateur, balance Bluetooth/Health Connect/Apple Health si intégration et consentement explicites. Ne pas prétendre mesurer le poids avec une caméra de smartphone standard.
- Taille : saisie validée ou estimation caméra uniquement avec protocole calibré (référence de taille connue, distance/caméra contrôlée, pose correcte, perspective compensée). L'estimation doit être marquée « estimation », avec intervalle/confiance et confirmation manuelle.
- Tour de taille / hanches / poitrine : saisie guidée ou estimation expérimentale avec consentement, guide de posture et calibration ; jamais présentée comme mesure médicale exacte.
- Historique : date, source, valeur, unité, qualité/confiance, validation, correction et suppression/export par l'utilisateur.

### Calcul IMC
Pour un adulte :
`IMC = poids_kg / (taille_m × taille_m)`.
Calcul déterministe côté application / backend, pas par LLM.
Les catégories adultes ne doivent pas être appliquées automatiquement aux enfants/adolescents ; prévoir une logique spécifique âge-sexe selon les références de croissance appropriées ou désactiver l'interprétation.
Afficher que l'IMC est un indicateur de dépistage et ne distingue pas masse musculaire, graisse et autres compositions corporelles. Ne pas produire de diagnostic.
Ne pas proposer de cible de poids dangereuse ou de perte de poids extrême.

### Automatisation réaliste
- Calcul instantané de l'IMC après validation des mesures.
- Graphiques de tendance à partir de mesures réellement enregistrées.
- Détection d'une saisie aberrante (ex. unité incorrecte) avec confirmation.
- Rappels configurables, jamais intrusifs.
- Synchronisation des données de santé uniquement après opt-in, scopes minimaux et possibilité de déconnexion.
- Pas de « scan corporel » qui invente un poids, un IMC ou un pourcentage de graisse.

## 5. Computer Vision : coach de mouvement

### Fonctionnalités candidates
1. Détection de pose en direct : squelette/landmarks affichés par-dessus le flux caméra.
2. Comptage de répétitions pour exercices pris en charge (squat, push-up, curl, shoulder press en premier prototype).
3. Détection de phases du mouvement (descente, position basse, montée) par machine à états + angles articulaires lissés.
4. Feedback technique simple et explicable : amplitude insuffisante, tempo trop rapide, alignement approximatif, caméra mal positionnée.
5. Historique des répétitions et qualité technique, avec score uniquement si validé par un protocole de test.
6. Mode analyse vidéo après séance, si le traitement temps réel est trop coûteux.

### Architecture recommandée pour le prototype
- MediaPipe Pose Landmarker / solution Google AI Edge, ou modèle MoveNet TensorFlow Lite après benchmark.
- Pipeline : caméra → prétraitement → landmarks → normalisation → angles / caractéristiques temporelles → machine à états ou classifieur → feedback.
- Traitement local en priorité pour limiter l'envoi de vidéos et protéger la vie privée.
- Le backend reçoit uniquement les résultats nécessaires si l'utilisateur accepte la synchronisation ; ne pas envoyer les vidéos brutes par défaut.
- Exécuter l'inférence hors du thread UI, limiter le nombre d'images traitées par seconde, mesurer FPS, latence, chauffe et batterie.
- Ajouter calibration du placement caméra, contrôle de visibilité du corps, éclairage, distance, orientation et nombre de personnes.
- Si confiance faible ou corps partiellement visible : afficher « analyse indisponible — repositionne la caméra », ne pas inventer une correction.
- Les conseils restent du coaching sportif général, pas un diagnostic médical. Ne pas affirmer qu'une posture est sans risque.

### Entraînement ML
- Démarrer par règles biomécaniques simples et mesurables + machine à états pour compter les répétitions.
- Ajouter un modèle supervisé seulement après constitution d'un jeu de données représentatif et autorisé.
- Séparer les personnes entre train/validation/test pour éviter la fuite de données par sujet.
- Évaluer par exercice, angle caméra, morphologie, vêtements, luminosité, équipement et niveaux d'expérience.
- Métriques : précision/rappel/F1 de reconnaissance, erreur de comptage, taux de faux feedback, latence p50/p95, taux de frames rejetées.
- Faire valider les consignes par un coach qualifié ; ne pas utiliser un score ML comme mesure médicale.

## 6. Features IA différenciantes

### A. AI Adaptive Coach
Génère un programme hebdomadaire ajusté selon objectifs déclarés, niveau, matériel, temps disponible, séances réellement réalisées, fatigue auto-déclarée et historique. L'utilisateur peut comprendre pourquoi un exercice est proposé. Toute modification du programme est confirmée avant enregistrement.

### B. Smart Exercise Vision
Comptage des répétitions, tempo, amplitude et feedback sur les exercices supportés. Pas de promesse « analyse tous les exercices » avant validation.

### C. Nutrition Vision
Photo d'un repas → détection de plats / ingrédients probables → propositions de portions → confirmation utilisateur → calcul à partir d'une base nutritionnelle. L'image seule ne permet pas de connaître précisément poids, huile, recette ou quantité ; afficher une fourchette et le degré d'incertitude. Ne jamais présenter une estimation comme mesure exacte.

### D. Coach nutrition tunisien
Recherche de plats locaux (couscous, ojja, lablabi, brik, salade méchouia, mlawi, etc.) dans une base documentée. Enregistrer variantes, ingrédients, méthode, poids comestible et portions. Les recettes maison nécessitent confirmation des ingrédients et quantités.

### E. Recovery & Readiness
Estimation de récupération à partir de données consenties : sommeil, activité, charge d'entraînement, fréquence cardiaque si disponible et fatigue déclarée. Score explicable, non médical, sans inférer de maladie.

### F. Smart Progress
Résumé hebdomadaire basé sur les vraies données : régularité, volumes, progression des charges, records, tendances de poids/IMC. Distinguer données observées, estimations et objectifs.

### G. AI Coach pour coachs
Aide à préparer des séances et suivre les athlètes selon autorisations. Les rôles Coach / Nutritionniste / Admin conservent les permissions déjà prévues ; accès aux données sensibles strictement limité.

### H. Ramadan / contexte local
Mode Ramadan optionnel : horaires et séances configurables, hydratation et nutrition éducatives, adaptation du volume d'entraînement. Ne pas donner de conseils médicaux ou religieux personnalisés.

### Contrat IA
- Les LLM ne calculent pas les métriques déterministes (IMC, calories de base, angles, répétitions).
- Réponses structurées JSON validées par schéma ; aucune réponse brute non validée dans l'UI.
- Versionner prompts et modèles, tester régressions, limiter les coûts/quota, timeout, retry contrôlé et fallback honnête.
- Guardrails : blessures, grossesse, maladies chroniques, troubles alimentaires, mineurs, dopage et régimes extrêmes → réponse prudente et orientation vers professionnel compétent.
- Ne jamais entraîner un modèle sur les données personnelles sans consentement explicite et base légale.
- Pas de clé fournisseur dans Flutter ; appels IA via backend sécurisé.

## 7. Recherche et préparation des données

### Sources à examiner
| Domaine | Source candidate | Usage | Vérifications obligatoires |
|---|---|---|---|
| Exercices / vidéo | Qualcomm QEVD | entraînement / évaluation de feedback sportif | Product License Agreement, accès, redistribution, consentements |
| Exercices / posture | Mendeley multi-view 7 exercises | prototype posture bonne/mauvaise | licence CC BY 4.0 de la version consultée, attribution, version exacte |
| Pose | MediaPipe Pose Landmarker | landmarks en direct | compatibilité plateforme, modèle, licence, performance |
| Nutrition | ANSES-CIQUAL 2025 | composition aliments | conditions de réutilisation, attribution, format et correspondance plats locaux |
| Nutrition | USDA FoodData Central | données nutritionnelles / API | clé API côté serveur, quotas, attribution, couverture locale limitée |
| Vidéo Flutter | `video_player` officiel | lecture vidéo | version Flutter/Dart, plateformes, formats et cycle de vie |
| Exercices communautaires | dépôts GitHub / ExerciseDB dérivés | exploration / prototype | droits distincts sur code, métadonnées, images, GIF et vidéos |

### Processus data engineering
1. Inventorier les sources et leur propriétaire.
2. Télécharger uniquement les jeux de données autorisés.
3. Enregistrer URL, date d'accès, version, licence, attribution, conditions commerciales et checksum.
4. Vérifier les fichiers, doublons, données corrompues, métadonnées manquantes et contenus sensibles.
5. Normaliser les noms, langues, unités, exercices, muscles, équipements et aliments.
6. Dédupliquer et créer des IDs stables.
7. Séparer train / validation / test sans fuite entre personnes.
8. Annoter avec un coach : mouvement, phase, erreur, angle de vue, qualité de l'annotation.
9. Documenter biais, limites, représentativité et conditions de capture.
10. Publier un `DATASET_CARD.md` par dataset et un registre de licences.
11. Ajouter tests de qualité automatiques au pipeline.
12. Versionner datasets et modèles ; permettre de reproduire un entraînement.

### Schémas de données minimaux
`Exercise`: id, name, aliases, muscleGroups, equipment, difficulty, instructions, safetyNotes, mediaRefs, supportedVisionAnalysis.
`ExerciseMedia`: id, exerciseId, type, url, thumbnail, duration, language, license, attribution, checksum.
`BodyMeasurement`: id, userId, type, value, unit, measuredAt, source, confidence, userConfirmed.
`PoseSession`: id, userId, exerciseId, startedAt, repetitions, metrics, modelVersion, confidence, consentRef.
`MealAnalysis`: id, userId, imageRef (facultatif et éphémère), detectedFoods, portionRange, confirmedFoods, nutritionSource, confidence, createdAt.
`CampaignPoster`: id, title, imageUrl, altText, language, ctaRoute, publishedAt, expiresAt, license.

## 8. Confidentialité, sécurité et santé
- Consentement distinct avant caméra, photos de repas, synchronisation santé et stockage des mesures.
- Indicateur caméra actif, arrêt immédiat et suppression facile des médias.
- Traitement local par défaut pour la pose ; aucune vidéo brute envoyée au serveur sans consentement clair.
- Chiffrement en transit et au repos ; contrôle d'accès par rôle et par propriétaire ; journalisation sans données sensibles.
- Minimisation des données, rétention limitée, export et suppression.
- Vérifier les obligations légales applicables au marché cible et aux stores avant lancement.
- Afficher les limites des estimations, et séparer clairement coaching sportif et avis médical.

## 9. Plan d'exécution pour Antigravity

### Phase 0 — Audit sans modification
- Lire le dépôt, `pubspec.yaml`, structure, routes, providers, modèles, services, DB, rôles et écrans.
- Confirmer les versions Flutter/Dart et la compatibilité des packages.
- Lancer `flutter analyze`, tests existants et build debug ; consigner les résultats réels.
- Inventorier les boutons, routes, vidéos, données statiques, TODO, appels API et fonctionnalités non connectées.
- Vérifier les secrets, permissions caméra, stockage, dépendances et licences des assets.
- Livrer architecture, matrice fonctionnalité/état, risques P0-P3, propositions et estimation. Aucun changement de code.

### Phase 1 — Données réelles et médias
- Définir modèles et repositories.
- Intégrer catalogue d'exercices et vidéos sous licence.
- Construire le lecteur robuste et les états UI.
- Ajouter la gestion des affiches de campagne et routes CTA vérifiées.
- Remplacer les données de démonstration seulement lorsque les vraies sources sont disponibles ; sinon afficher un état vide honnête.

### Phase 2 — Profil et mesures
- Historique poids/taille/IMC, validation unités et valeurs, calcul déterministe.
- Connexion santé uniquement en opt-in.
- Estimation caméra en prototype séparé, calibrée et confirmée manuellement.

### Phase 3 — Computer Vision MVP
- Prototype sur 2 exercices (squat et curl) avant extension.
- Pose landmarks, calibration, comptage, feedback explicable, contrôle qualité.
- Tests sur plusieurs appareils, morphologies, angles, éclairages et vêtements.
- Mode sans caméra / fallback manuel toujours disponible.

### Phase 4 — Nutrition IA
- Intégrer sources nutritionnelles, portions et recettes locales.
- Photo → suggestions → confirmation → calcul nutritionnel sourcé.
- Évaluer sur un dataset annoté et consentant ; afficher fourchettes et incertitude.

### Phase 5 — AI Adaptive Coach
- Recommandations personnalisées, explicables et validées.
- Historique, quotas, versioning, garde-fous et feedback utilisateur.

### Phase 6 — 3D et campagnes
- Prototype anatomie GLB, sélection réelle des muscles et performance.
- Intégrer les affiches et campagnes ; CTA réels, analytics respectueux de la vie privée.
- Tests sur appareils bas/milieu/haut de gamme.

### Phase 7 — Stabilisation
- Tests unitaires, widget, intégration, sécurité, offline, performance et accessibilité.
- Vérifier tous les boutons et routes ; aucun contrôle décoratif sans action.
- Rapport final avec captures, tests réellement exécutés, limitations et éléments non terminés.

### Règles impératives
- Une branche Git par phase ; commits petits et réversibles.
- Ne jamais écraser les fonctionnalités existantes.
- Ne jamais ajouter une dépendance sans vérifier sa compatibilité et sa maintenance.
- Ne jamais inventer données, résultats ML, mesures, vidéos, licences ou tests.
- Toute fonctionnalité non implémentée doit être marquée « à venir » ou masquée, jamais simulée.
- À la fin de chaque phase : fichiers modifiés, raisons, commandes exécutées, sorties de tests, risques et approbation avant phase suivante.

---

## 10. Sources web de départ (consultées le 2 décembre 2026)

- Flutter `video_player` : https://pub.dev/packages/video_player
- Documentation Flutter lecture vidéo : https://docs.flutter.dev/cookbook/plugins/play-video
- Google AI Edge — MediaPipe samples et starter Flutter : https://developers.google.com/edge/mediapipe/demos
- `mediapipe_vision` Dart API : https://pub.dev/documentation/mediapipe_vision/latest/
- Qualcomm Exercise Video Dataset : https://www.qualcomm.com/developer/software/qevd-dataset
- Mendeley — Multi-View Raw Video Dataset of Seven Fitness Exercises : https://data.mendeley.com/datasets/kgbb3yn47p
- ANSES-CIQUAL 2025 : https://ciqual.anses.fr/cms/en/2025-anses-ciqual-table
- ANSES — table Ciqual : https://www.anses.fr/fr/article/table-composition-nutritionnelle-du-ciqual
- USDA FoodData Central API : https://fdc.nal.usda.gov/api-guide/
- USDA FoodData Central datasets : https://fdc.nal.usda.gov/download-datasets/
- OMS — obésité et surpoids / calcul IMC : https://www.who.int/news-room/fact-sheets/detail/obesity-and-overweight

**Important :** cette liste est un point de départ de recherche, pas une autorisation automatique d'utiliser ou redistribuer les données. Vérifier les licences, versions et conditions en vigueur avant intégration.
