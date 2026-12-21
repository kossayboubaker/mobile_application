# Catalogue des datasets — Sport Energy

## État d'acquisition

Inventaire réalisé sur les fichiers déjà présents, sans téléchargement additionnel. Les sources « disponibles » ne sont pas automatiquement autorisées pour chaque usage ; voir [DATASET_LICENSES.md](./DATASET_LICENSES.md).

| Source | Classement | État local / décision |
|---|---|---|
| ANSES CIQUAL 2025 | Dépôt public référencé | Déjà présent et hash vérifié ; la licence Etalab 2.0 vient du manifeste legacy, mais la notice de l'enregistrement exact doit être confirmée avant réutilisation produit. |
| USDA FoodData Central | API / téléchargement public | CC0 ; aucun extrait ciblé défini, donc pas de téléchargement. |
| Open Food Facts | API / dump public | ODbL pour la base, licences distinctes pour le contenu et les images ; pas de dump complet. |
| Free Exercise DB (`yuhonas`) | Dépôt public | JSON existant vérifié ; droits des images référencées évalués séparément. |
| Free Exercise DB API (`michael-lemarec`) | Dépôt/API public | Licence MIT du code seulement ; droits du contenu et des médias non établis. |
| wger exerciseinfo | API publique | 979 enregistrements locaux vérifiés ; licence par élément, 95 auteurs absents sur des entrées CC BY-SA. |
| wger vidéos | API publique pour métadonnées | 176 références locales ; aucun média vidéo téléchargé. |
| Mendeley Seven Fitness Exercises | Accès public au dépôt | CC BY 4.0 identifié ; autorisations liées aux personnes filmées à confirmer. |
| MM-Fit | Zenodo public | CC BY 4.0 indiqué ; 40,8 Go annoncés, contre 20,3 Go libres ; non téléchargé. |
| UI-PRMD | Téléchargement public | PDDL 1.0 déclaré par les auteurs ; données cinématiques de rééducation, pas des vidéos générales de fitness. |
| Qualcomm QEVD | Inscription/accord | Licence de recherche interne ; non autorisé pour un usage commercial selon la licence publiée. |
| RepDB free tier | Dépôt public | Usage commercial intégré autorisé avec attribution ; redistribution en dataset non autorisée. |

## Fichiers locaux vérifiés

Les cinq fichiers de données brutes déjà présents ont été comparés à `data/raw/sources_manifest.json`. Les tailles et SHA-256 concordent :

| Fichier | Octets | SHA-256 | Enregistrements |
|---|---:|---|---:|
| `ciqual_2025.xlsx` | 1 541 998 | `5555c572fa3735991298d832d0427788fa69a11b4fd20a5d580d58942369fbb0` | 3 484 aliments préparés |
| `free_exercise_db.json` | 1 005 327 | `5bb747e3fc658f095a60dcbf6d53c96627acdcc6ffb6fffde86f7e26995d40bf` | 876 exercices |
| `wger_exerciseinfo.json` | 7 307 650 | `5ed61539d13ac697083d5ca01e9b5bdb02c84e5d144f43e7c37f6ce6ed398498` | 979 éléments |
| `wger_licenses.json` | 761 | `5c0f35f4f321c53a6865f1e8052b001ac051c73d29266102192a51434ec16bdf` | 5 licences |
| `wger_videos_all.json` | 121 964 | `66196b2aa5579473d88b422cbfdd2bdc67a9f63c29a3ed0d1e8a029386e83ad2` | 176 références |

Les métadonnées vidéo wger déclarent 1 686 677 069 octets de médias, mais les fichiers MP4 ne sont pas dans `data/raw/`. Ce volume est une somme déclarée par la source, pas un téléchargement vérifié.

## Manifeste

[`data/manifests/dataset_sources.json`](../../data/manifests/dataset_sources.json) enregistre URL, version, statut, licence, attribution, droits distincts, fichiers, tailles, hashes, volumes et script de préparation. Les horodatages de récupération des fichiers legacy sont indiqués `unknown`, car le manifeste historique ne les conservait pas. Les sources non acquises portent explicitement `not downloaded` et ne prétendent pas avoir une taille ou un hash local.

## Règles d'utilisation

- Distinguer métadonnées, bases, images et vidéos : une licence de code ou de texte ne vaut pas clearance média.
- Pour wger, appliquer la licence et l'attribution de chaque enregistrement ; ne pas réutiliser les 95 entrées CC BY-SA sans auteur déclaré avant clarification.
- Ne pas distribuer les données Open Food Facts ou leurs dérivés sans analyser les obligations ODbL/share-alike et les droits des images.
- Ne pas télécharger MM-Fit avec l'espace actuellement disponible.
- Ne pas acquérir QEVD pour le produit sous la licence de recherche publiée.
- Les fichiers destinés à l'entraînement doivent être séparés du catalogue produit et des médias exposés aux utilisateurs.
