# SPORT ENERGY — DATASET ACQUISITION PLAYBOOK

## 1. Objectif

Récupérer des données réelles, autorisées et traçables pour Sport Energy. Ce document est un plan de travail, pas une preuve que les fichiers ont déjà été téléchargés.

## 2. Sources nutritionnelles

### CIQUAL / ANSES
- Table 2025 : https://ciqual.anses.fr/cms/en/2025-anses-ciqual-table
- ANSES : https://www.anses.fr/fr/article/table-composition-nutritionnelle-du-ciqual
- Utilité : composition nutritionnelle d'aliments génériques.
- Action : récupérer l'export officiel disponible, conserver la version et les unités, analyser les colonnes, normaliser sans perdre les identifiants d'origine.
- Licence : vérifier la notice attachée à la version téléchargée et conserver attribution/conditions.

### USDA FoodData Central
- Datasets : https://fdc.nal.usda.gov/download-datasets/
- API guide : https://fdc.nal.usda.gov/api-guide/
- Utilité : données nutritionnelles détaillées, aliments génériques et produits de marque.
- Action : commencer par les catégories pertinentes ou un échantillon de développement ; ne pas télécharger le dump complet sans vérifier espace disque et besoin.
- API : gérer la clé uniquement côté serveur/variables d'environnement, jamais dans Flutter ou Git.
- Licence/attribution : vérifier les conditions officielles en vigueur.

### Open Food Facts
- Site : https://world.openfoodfacts.org/
- Documentation : https://openfoodfacts.github.io/documentation/
- Données : https://static.openfoodfacts.org/data/
- Utilité : produits emballés, marques, codes-barres, ingrédients et nutrition.
- Action : utiliser l'API ou un dump filtré par catégories/pays si possible. Le dump complet peut être très volumineux.
- Licence : base sous ODbL ; vérifier attribution, partage à l'identique et conditions applicables avant redistribution.

## 3. Sources Computer Vision

### Mendeley — Seven Fitness Exercises, Good/Bad Form
- https://data.mendeley.com/datasets/kgbb3yn47p
- Utilité : vidéos de sept exercices avec labels de qualité de forme, bon point de départ pour un POC.
- Action : vérifier la version, le fichier d'archive, la licence de la version sélectionnée, les annotations et les conditions de réutilisation.
- Commencer par télécharger et inspecter le dataset complet uniquement si l'espace disque et les droits le permettent.

### MM-Fit
- https://mmfit.github.io/
- Zenodo : https://doi.org/10.5281/zenodo.7607736
- Utilité : vidéos RGB/depth et données multimodales synchronisées.
- Attention : archives volumineuses. Vérifier les conditions d'accès et le stockage avant téléchargement.

### UI-PRMD
- https://www.idahofallshighered.org/vakanski/ui-prmd.html
- Utilité : mouvements de rééducation et données de capture de mouvement.
- Ce dataset n'est pas un substitut à des vidéos variées de musculation. Vérifier licence et conditions.

### Qualcomm QEVD
- https://www.qualcomm.com/developer/software/qevd-dataset
- Utilité : données d'exercices à évaluer pour compléter les expériences.
- Accès et licence : vérifier les accords et conditions directement auprès de Qualcomm.

## 4. Bibliothèques de catalogue / démonstration

- Free Exercise DB : https://github.com/michael-lemarec/free-exercise-db-api
- RepDB : https://github.com/RepDB/exercise-dataset
- wger API : https://wger.de/en/software/api
- MediaPipe Pose Landmarker : https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker
- MediaPipe demos : https://developers.google.com/edge/mediapipe/demos

**Séparer impérativement :**
1. dataset d'entraînement/évaluation avec annotations ;
2. catalogue d'exercices et métadonnées ;
3. médias/vidéos montrés aux utilisateurs.

Une licence de code ou de métadonnées ne donne pas automatiquement les droits sur les vidéos/images liées.

## 5. Stockage proposé

```text
data/
  raw/          # archives originales non modifiées
  processed/    # données nettoyées et normalisées
  annotations/  # labels, landmarks, segments, évaluations
  external/     # ressources externes dont la licence autorise le stockage
  manifests/    # provenance, licence, checksum, statistiques
```

Ne pas committer des archives lourdes ou des données sous licence restrictive dans Git. Utiliser un stockage local ou un stockage objet approprié, avec instructions de récupération.

## 6. Manifeste obligatoire par source

Chaque source doit avoir un fichier JSON ou YAML comprenant au minimum :

- dataset_id
- title
- source_url
- download_url ou endpoint API
- version
- retrieved_at (UTC)
- license_name
- license_url
- attribution
- redistribution_allowed
- commercial_use_allowed
- training_allowed
- files[]
- file_size_bytes
- sha256
- record_count
- schema
- preprocessing_script
- quality_report
- status: planned / access_required / downloaded / verified / rejected

Si une information est inconnue, écrire `unknown` et bloquer l'utilisation concernée. Ne jamais supposer qu'un dataset est libre.

## 7. Nettoyage reproductible

- conserver les originaux dans `raw/` ;
- ne jamais écraser les sources ;
- documenter les transformations ;
- normaliser les unités, langues, identifiants et valeurs manquantes ;
- détecter doublons et valeurs aberrantes ;
- garder les références d'origine ;
- séparer train/validation/test au niveau participant quand cela évite la fuite de données ;
- calculer checksums ;
- produire un rapport avant/après ;
- versionner les datasets préparés.

## 8. Règles de sécurité et confidentialité

- Ne pas collecter de vidéos de personnes depuis Internet sans droit et base légale.
- Ne pas utiliser de vidéos privées ou d'utilisateurs sans consentement explicite.
- Ne pas stocker de données de santé personnelles dans un dataset de développement.
- Les données de test synthétiques doivent être clairement étiquetées et ne jamais être présentées comme réelles.
- Les clés API restent côté serveur.

## 9. Ordre de récupération recommandé

1. CIQUAL : première base nutritionnelle.
2. USDA : compléter les aliments et nutriments manquants.
3. Open Food Facts : produits emballés et codes-barres, par API/filtrage.
4. Mendeley : POC CV.
5. Catalogue d'exercices : métadonnées d'abord, médias ensuite après vérification des droits.
6. MM-Fit / UI-PRMD / QEVD : seulement après analyse de besoin, capacité disque et licence.

## 10. Definition of Done acquisition

Aucun dataset n'est « prêt » tant que :
- licence et usage prévu sont compatibles ;
- source et version sont connues ;
- les fichiers sont présents et lisibles ;
- checksum et taille sont enregistrés ;
- schéma et nombre d'enregistrements sont contrôlés ;
- nettoyage est reproductible ;
- rapport qualité est disponible ;
- les données sont liées à leur provenance.
