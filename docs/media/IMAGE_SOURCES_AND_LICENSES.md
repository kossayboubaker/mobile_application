# SPORT ENERGY — Sources et licences des médias

Portée : médias versionnés dans `fitness_gym_works/` (inventaire complet :
`docs/media/fitness_gym_works_inventory.{md,json}` ; table machine-lisible :
`docs/media/media_licenses.csv`).

## 1. Statut de licence — À VÉRIFIER

Les médias proviennent de **sources tierces fournies par le propriétaire du
projet** (extraits Pinterest du compte `kossayboubaker45`, captures Instagram et
clips « Muscu / fitness_gym »). **La licence de ces médias n'est pas documentée
dans le dépôt et n'a pas été vérifiée.**

Conséquence appliquée dans le code :

- Aucune licence fausse n'est déclarée : les documents `local_video` et les
  payloads ne contiennent **pas** de champ `license`/`licenseUrl` inventé ; seule
  une mention `attribution` neutre (« média de démonstration local du projet »)
  est posée, et elle **n'est pas** affichée comme une licence dans l'UID.
- Les exercices **non** câblés continuent d'afficher les métadonnées de source
  d'origine (ex. wger.de, CC-BY-SA) issues du catalogue.

**Action propriétaire requise** : confirmer la titularité/les droits ou remplacer
ces médias avant toute diffusion publique.

## 2. Répartition des médias

| Catégorie | Nombre | Détail |
| --- | --- | --- |
| Vidéos uniques | 85 | 30 câblées à un exercice, 55 non assignées |
| Vidéos en doublon | 27 | doublons exacts (SHA-256) |
| Images | 17 (15 uniques) | captures verticales, non indexées par exercice |
| GIF | 2 | `fitness_gym(GIF).gif`, `fitness_gym(GIF)_1.gif` (360×360, 432×432) |

## 3. Usage dans l'application

| Type de média | Utilisation |
| --- | --- |
| Vidéos (30 câblées) | Lecteur intégré dans la fiche d'exercice (`VideoPlayerWidget`) via `/media/videos/...` |
| Vidéos (55 non câblées) | Réserve — non affichées |
| Images JPG | Non utilisées comme illustration d'exercice (contenu marketing/captures) |
| GIF | Réserve — non utilisés (animations génériques, pas par exercice) |

Les **images de prévisualisation** des fiches d'exercices proviennent, elles, du
champ `image` du catalogue (photos sourcées/attribuées) ou du poster local
`assets/images/posters/`. Les GIFs fournis ne sont pas, à ce stade, rattachables à
un exercice précis ; ils restent documentés et disponibles.

## 4. Origine par fichier

Voir la colonne `origin` de `docs/media/media_licenses.csv` :

- `Pinterest (compte kossayboubaker45)` — fichiers `Pinterest-*` ;
- `Instagram` — `Instagram.jpeg` ;
- `Fourni par le projet (fitness_gym_works)` — noms `Muscu*`, `fitness_gym*`,
  `Glute*`, etc.

## 5. Traçabilité

Chaque média dispose dans l'inventaire et le CSV de : empreinte SHA-256,
dimensions, taille, codec, durée, doublon éventuel — permettant de reconstituer
et de contrôler l'ensemble des fichiers utilisés par l'application.
