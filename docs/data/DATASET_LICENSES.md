# Licences et droits d'usage des datasets

Cette revue distingue les licences de code, de bases, de contenus et de médias. Elle ne constitue pas un avis juridique. La licence d'un dataset ne garantit pas les droits de la personne filmée, le droit à l'image, le consentement, les droits de tiers ou la conformité au pays de lancement.

## Synthèse par source

| Source | Licence / droits établis | Commercial | Redistribution | Entraînement | Décision |
|---|---|---:|---:|---:|---|
| CIQUAL 2025 | Licence Ouverte Etalab 2.0 inscrite au manifeste local ; notice de l'enregistrement exact non revalidée | À confirmer pour cette version précise | À confirmer pour cette version précise | À confirmer pour cette version précise | Copie locale vérifiée en intégrité ; confirmer manuellement la notice CIQUAL avant réutilisation produit. |
| USDA FoodData Central | CC0 1.0 / domaine public selon le guide USDA ; attribution demandée | Oui | Oui | Oui | Réutilisation permise ; choisir un extrait utile avant acquisition. |
| Open Food Facts | Base ODbL 1.0, contenus sous Database Contents License, images CC BY-SA 3.0 | Oui, sous obligations | Oui, avec attribution/share-alike applicables | À analyser pour l'usage modèle visé | API/échantillon ciblé seulement après choix des catégories/pays et revue des effets ODbL. |
| Free Exercise DB (`yuhonas`) | The Unlicense pour le contenu du dépôt ; droits des images/illustrations à vérifier séparément | Oui pour le contenu couvert | Oui pour le contenu couvert | Oui pour le contenu couvert | Texte/métadonnées locaux conservés ; aucune image référencée n'est automatiquement approuvée. |
| `michael-lemarec/free-exercise-db-api` | MIT identifiée pour le logiciel ; cela ne concède pas les droits sur données et démos | Inconnu pour médias/données | Inconnu | Inconnu | Ne pas assimiler licence du serveur/code à celle du catalogue ou des médias. |
| wger exerciseinfo | Licence par entrée : 821 CC BY-SA 4.0, 132 CC BY-SA 3.0, 26 CC0 dans le snapshot local | Oui avec obligations | Oui avec attribution/share-alike | Oui si obligations respectées | Les entrées sans auteur restent exclues ; l'export application filtre l'attribution par entrée. |
| wger vidéos | 176 références mappées à CC BY-SA 4.0 ; le mainteneur confirme la création et la licence des vidéos attribuées à Goulart | Oui sous licence et attribution | Oui sous licence et attribution/share-alike | Non confirmé pour entraînement | 89 références intégrées après contrôle d'attribution ; diffusion à distance, pas de fichier vidéo téléchargé. Les droits à l'image/publicité restent à évaluer. |
| Mendeley Seven Fitness Exercises, V3 | CC BY 4.0, DOI `10.17632/kgbb3yn47p.3` | Oui au titre du droit d'auteur | Oui au titre du droit d'auteur avec attribution | Oui au titre du droit d'auteur avec attribution | Usage global non validé : faire confirmer autorisations des 26 personnes filmées et droit à l'image avant acquisition/entraînement. |
| MM-Fit | CC BY 4.0 pour l'enregistrement Zenodo 7607736 | Oui au titre du droit d'auteur | Oui au titre du droit d'auteur avec attribution | Oui au titre du droit d'auteur avec attribution | Non téléchargé : 40,8 Go excèdent l'espace libre ; droits liés aux vidéos restent à contrôler. |
| UI-PRMD | PDDL 1.0 indiqué par les auteurs | Oui | Oui | Oui | Licence ouverte ; données articulaires de rééducation, pertinence limitée pour l'analyse de vidéos de musculation. |
| Qualcomm QEVD | Qualcomm Data Research License : traitement interne pour recherche ; grant non transférable/non sous-licenciable et usage commercial exclu | Non | Non | Recherche interne seulement | Rejeté pour un produit commercial sous les conditions publiées. |
| RepDB free tier | Licence de données propriétaire : usage à l'intérieur d'applications commerciales avec attribution visible ; pas de republication en dataset | Oui, dans l'application avec attribution | Non pour redistribution bulk/dataset | Inconnu ; dérivation générative depuis les images explicitement interdite | Potentiel catalogue produit uniquement ; ne pas utiliser pour entraîner un modèle sans accord explicite. |

## Détails importants

### CIQUAL / ANSES

La copie locale `ciqual_2025.xlsx` est déjà présente et correspond en taille et SHA-256 au manifeste historique. Ce manifeste inscrit Etalab 2.0 ; les conditions officielles générales de cette licence autorisent réutilisation commerciale et adaptation avec attribution. Cependant, le dépôt DOI `10.57745/RDMHWY` a bloqué la consultation automatisée dans cette revue : la licence de l'enregistrement exact n'est donc pas entièrement vérifiée. Confirmer sa notice et conserver la preuve avant réutilisation produit.

### USDA FoodData Central

Le guide officiel indique que les données USDA sont en domaine public/CC0, sans autorisation préalable, et demande de citer FoodData Central. Une clé API est requise pour l'API et doit rester hors du client et du dépôt. Aucun extrait ni version ciblée n'a été sélectionné.

### Open Food Facts

La licence officielle distingue la base (ODbL), les contenus individuels (Database Contents License) et les images (CC BY-SA 3.0). La réutilisation commerciale n'exempte pas d'attribution ni d'obligations share-alike. Les droits d'images peuvent inclure des éléments tiers. Le dump complet n'est pas téléchargé ; l'API ou un filtrage limité au pays/catégories sera préférable si besoin défini.

Dans le snapshot wger local, les 95 entrées sans `license_author` relèvent toutes de CC BY-SA 3.0 ou 4.0 ; les 26 entrées CC0 ont un auteur renseigné. Les entrées CC BY-SA sans attribution complète sont écartées jusqu'à clarification.

### Catalogue média d'exercices intégré à l'application

`scripts/prepare_datasets/export_exercise_media_catalog.py` produit `assets/data/exercise_catalog.json` sans recopier les images référencées par Free Exercise DB, car leurs droits individuels ne sont pas établis dans ce projet. L'export ne conserve que les images wger dont l'URL est hébergée par `wger.de`, la licence est reconnue et l'auteur du média est renseigné (ou le média est explicitement CC0). Les vidéos sont restreintes aux références wger CC BY-SA 4.0 dont l'auteur est présent et dont l'existence est confirmée par le catalogue préparé.

Le snapshot produit contient **958 fiches**, **40 images** et **89 vidéos**. Trois fiches wger liées à des vidéos sont exclues parce que l'auteur des métadonnées de l'exercice manque. Les fiches n'ayant pas de média autorisé gardent un état sans image/vidéo ; aucune durée d'entraînement, répétition ou série n'est inventée. L'interface affiche les crédits et ouvre les pages source et licence.

Le mainteneur de wger indique que Goulart a créé les vidéos, qu'elles sont diffusées sous CC BY-SA 4.0 et que la source peut être liée dans l'attribution : [discussion wger #2597](https://github.com/wger-project/wger/discussions/2597). Cette confirmation de paternité/licence ne constitue pas un avis juridique ni une vérification indépendante des droits à l'image. Le produit doit conserver l'attribution, le lien de licence et les obligations ShareAlike applicables.

### Mendeley et MM-Fit

Les pages des dépôts indiquent CC BY 4.0, ce qui permet des usages commerciaux/adaptés sous attribution au titre du droit d'auteur. Creative Commons ne confère pas automatiquement les droits à la vie privée, à l'image ou à la personnalité. Les pages examinées ne démontrent pas ici les autorisations requises pour réutiliser les images de personnes dans un produit ou pour entraîner un modèle commercial. Cette lacune bloque l'acquisition/réutilisation produit tant qu'elle n'est pas levée.

La licence RepDB free-tier limite l'utilisation aux applications et interdit explicitement la dérivation générative à partir de ses images. Les droits d'entraînement ordinaires ne sont pas explicitement établis : ne pas utiliser le lot pour l'entraînement sans accord écrit.

### Qualcomm QEVD

La licence officielle accorde un droit limité, non transférable et non sous-licenciable de traiter les données en interne dans un but de recherche. Elle exclut explicitement tout usage commercial et la redistribution ; ce dataset n'est donc pas retenu pour le produit.

## Références officielles consultées

- [ANSES CIQUAL 2025](https://ciqual.anses.fr/cms/en/2025-anses-ciqual-table) et [Licence Ouverte 2.0 — data.gouv.fr](https://www.data.gouv.fr/datasets/licence-ouverte-2-0).
- [USDA FoodData Central API guide](https://fdc.nal.usda.gov/api-guide/).
- [Open Food Facts — licences et conformité](https://openfoodfacts.github.io/openfoodfacts-server/api/tutorials/license-be-on-the-legal-side/).
- [Mendeley Data — dataset Seven Fitness Exercises](https://data.mendeley.com/datasets/kgbb3yn47p).
- [MM-Fit — Zenodo 7607736](https://zenodo.org/records/7607736).
- [UI-PRMD — site des auteurs](https://www.idahofallshighered.org/vakanski/ui-prmd.html) et [PDDL 1.0](https://opendatacommons.org/licenses/pddl/1-0/).
- [Qualcomm QEVD](https://www.qualcomm.com/developer/software/qevd-dataset) et [licence de recherche Qualcomm](https://www.qualcomm.com/content/dam/qcomm-martech/dm-assets/documents/Dataset-Research-License-Feb-25-2025.pdf).
- [Free Exercise DB — dépôt](https://github.com/yuhonas/free-exercise-db) et [Unlicense](https://github.com/yuhonas/free-exercise-db/blob/main/LICENSE.md).
- [Free Exercise DB API — dépôt](https://github.com/michael-lemarec/free-exercise-db-api).
- [wger — licence du logiciel et données initiales](https://wger.readthedocs.io/en/latest/).
- [wger — confirmation du mainteneur sur les vidéos Goulart](https://github.com/wger-project/wger/discussions/2597).
- [RepDB — licence des données](https://github.com/RepDB/exercise-dataset/blob/main/LICENSE-DATA.md).

**Aucun fichier externe supplémentaire n'a été téléchargé.** Les statuts et champs inconnus sont tenus dans [`data/manifests/dataset_sources.json`](../../data/manifests/dataset_sources.json).
