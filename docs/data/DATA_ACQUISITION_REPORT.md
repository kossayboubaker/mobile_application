# Rapport d'acquisition et qualité des données — Phase 2

## Résumé exécutif

- Aucun nouveau dataset ni média n'a été téléchargé pendant cette phase.
- La source CIQUAL 2025 est déjà présente. Les cinq fichiers raw existants passent les contrôles de taille et SHA-256.
- Les tests existants de préparation/qualité passent : **8 tests**.
- La validation des catalogues préparés constate 961 exercices, 3 484 aliments CIQUAL, 70 plats curés et des splits 670/145/146 sans chevauchement.
- Les sources supplémentaires n'ont pas été acquises lorsqu'elles étaient redondantes, sans besoin d'usage défini, sous conditions d'accès, ou avec des droits personnes/médias non établis.

## Vérifications d'environnement

- Espace libre sur C: **20,30 Go** au moment du contrôle.
- Environnement : Python **3.13.4**, Flutter **3.50.1 stable**, Dart **3.14.0**.
- Accès réseau de recherche : les pages USDA, Open Food Facts, Mendeley, MM-Fit, UI-PRMD, wger et Qualcomm ont répondu. Le dépôt DataCite/Recherche Data Gouv a bloqué l'extraction automatisée avec une page anti-bot ; une URL ANSES de référence a renvoyé 404 pendant cette vérification. La copie locale CIQUAL a été vérifiée indépendamment par taille/hash.
- Aucun dataset téléchargé durant la Phase 2 ; aucune clé API externe utilisée.

## Inventaire raw vérifié

| Fichier | Octets | SHA-256 | Contenu / preuve |
|---|---:|---|---|
| `ciqual_2025.xlsx` | 1 541 998 | `5555c572fa3735991298d832d0427788fa69a11b4fd20a5d580d58942369fbb0` | Table 2025 existante ; pipeline parse 3 484 aliments. |
| `free_exercise_db.json` | 1 005 327 | `5bb747e3fc658f095a60dcbf6d53c96627acdcc6ffb6fffde86f7e26995d40bf` | 876 enregistrements JSON. |
| `wger_exerciseinfo.json` | 7 307 650 | `5ed61539d13ac697083d5ca01e9b5bdb02c84e5d144f43e7c37f6ce6ed398498` | 979 entrées : 821 CC BY-SA 4.0, 132 CC BY-SA 3.0, 26 CC0 ; 95 entrées CC BY-SA sans `license_author`. |
| `wger_licenses.json` | 761 | `5c0f35f4f321c53a6865f1e8052b001ac051c73d29266102192a51434ec16bdf` | 5 entrées de taxonomie licence. |
| `wger_videos_all.json` | 121 964 | `66196b2aa5579473d88b422cbfdd2bdc67a9f63c29a3ed0d1e8a029386e83ad2` | 176 références vidéo ; taille média cumulée déclarée : 1 686 677 069 octets ; aucun MP4 local. |

Les copies préparées recensent 961 exercices (92 avec référence vidéo jugée vérifiée par le pipeline), 3 484 aliments CIQUAL et 70 plats curés. Les classes des splits sont 670 entraînement, 145 validation et 146 test. Les splits portent sur les entrées catalogue ; ils ne prouvent pas une séparation indépendante des participants pour un entraînement vidéo.

## Décisions d'acquisition

| Source envisagée | Résultat et décision |
|---|---|
| CIQUAL | Etalab 2.0 est inscrit au manifeste legacy et les conditions générales officielles ont été consultées ; la notice DOI exacte est inaccessible à l'extraction automatisée. Fichier déjà présent et checksum confirmé ; pas de doublon téléchargé. Confirmer la notice avant réutilisation produit. |
| USDA ciblé | Données CC0 et attribution demandée ; aucun pays/catégorie/nutriment complémentaire n'a été spécifié. CIQUAL existe déjà : pas d'extrait arbitraire ajouté. |
| Open Food Facts | ODbL pour la base et CC BY-SA 3.0 pour les images. Pas de dump complet ; choix d'un pays et de catégories requis avant API/extrait et revue share-alike. |
| Mendeley V3 | CC BY 4.0 déclaré, mais les éléments examinés ne suffisent pas à confirmer droits à l'image/consentements des 26 sujets filmés. Aucun téléchargement ni entraînement. |
| MM-Fit | Zenodo indique 40,8 Go pour le record examiné, supérieur aux 20,30 Go libres. Aucun téléchargement ; les vidéos imposent aussi une revue de droits humains/médias. |
| UI-PRMD | PDDL 1.0 déclaré par les auteurs ; données de positions/angles de 10 mouvements de rééducation. Non requis pour le besoin de vidéo de musculation observé. |
| Qualcomm QEVD | Licence de recherche interne seulement, sans usage commercial ni redistribution ; source rejetée pour le produit sous ces conditions. |
| Free Exercise DB et wger | Les fichiers déjà acquis suffisent pour le catalogue de test. L'usage des images, les licences par enregistrement, l'attribution wger et ShareAlike doivent être respectés. Aucun nouveau média n'a été récupéré. |
| RepDB | Usage commercial intégré possible avec attribution ; redistribution du dataset interdite et entraînement non établi (dérivation générative des images interdite) ; pas acquis. |

## Tests et scripts

Contrôles exécutés :

- `python scripts/data_pipeline/test_pipeline.py` — **8 tests réussis**, incluant unicité, champs requis, nutrition, CV et splits.
- `scripts/prepare_datasets/validate_quality.py` — vérifie hashes raw, schémas/counts de catalogue et couverture/disjonction des splits ; produit `data/manifests/data_quality_report.json`.
- `python -m unittest discover -s scripts/prepare_datasets` — tests des cas d'intersection, couverture et identifiants du validateur.
- `python -m unittest discover -s scripts/download_datasets` — le script CIQUAL skippe un fichier local valide, ne remplace pas un fichier non conforme, et teste le flux d'installation avec une réponse locale simulée. Aucun accès réseau n'est fait par les tests.

Le script historique `scripts/data_pipeline/download_sources.py` n'a pas été lancé ; son manifeste ne documente pas les horodatages par source et son résumé wger n'est pas assez fin pour les exceptions d'attribution relevées. Les nouveaux fichiers de manifeste distinguent métadonnées et médias et inscrivent les incertitudes.

## Risques et limites

1. Une licence de dataset ne règle pas automatiquement vie privée, consentement et droit à l'image des personnes filmées.
2. Les données wger exigent un contrôle par élément ; les 95 entrées CC BY-SA sans auteur ne sont pas autorisées à être réutilisées sur la seule base du lot.
3. La source Free Exercise DB de la copie locale (`yuhonas`) ne doit pas être confondue avec le dépôt API `michael-lemarec` : MIT sur le serveur ne prouve pas les droits sur chaque média.
4. Les sources nutritionnelles CIQUAL/USDA et OFF ne justifient pas une valeur nutritionnelle de recette sans recette, portion et provenance précises.
5. Aucun dataset de vision n'a été téléchargé ; aucun modèle n'a été entraîné, et les chiffres pipeline ne sont pas des métriques de précision.
6. Le marché, les catégories de produits, le besoin d'entraînement commercial et la cible de distribution ne sont pas définis ; toute acquisition additionnelle est suspendue jusqu'à ces critères.

## Emplacements

- Catalogue : [`DATASET_CATALOG.md`](./DATASET_CATALOG.md)
- Revue de licences : [`DATASET_LICENSES.md`](./DATASET_LICENSES.md)
- Manifeste détaillé : [`data/manifests/dataset_sources.json`](../../data/manifests/dataset_sources.json)
- Rapport de qualité calculé : [`data/manifests/data_quality_report.json`](../../data/manifests/data_quality_report.json)
- Téléchargement CIQUAL épinglé : `scripts/download_datasets/download_ciqual_2025.py`
- Validation des données préparées : `scripts/prepare_datasets/validate_quality.py`

**Fin de Phase 2. Aucun dataset additionnel n'a été acquis ; arrêt en attente d'une nouvelle approbation.**
