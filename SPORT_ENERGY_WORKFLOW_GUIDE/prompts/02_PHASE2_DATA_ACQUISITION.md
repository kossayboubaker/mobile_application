# PROMPT — PHASE 2 : ACQUISITION ET NETTOYAGE DES DATASETS

Précondition : Phase 1 approuvée et risques critiques traités/acceptés.

Lis `docs/workflow/DATASET_ACQUISITION_PLAYBOOK.md` et les rapports de Phase 0. Vérifie l'espace disque, l'environnement, l'accès réseau et les licences actuelles.

Sources à examiner :
- CIQUAL : https://ciqual.anses.fr/cms/en/2025-anses-ciqual-table
- USDA : https://fdc.nal.usda.gov/download-datasets/ et https://fdc.nal.usda.gov/api-guide/
- Open Food Facts : https://static.openfoodfacts.org/data/ et https://openfoodfacts.github.io/documentation/
- Mendeley Fitness Dataset : https://data.mendeley.com/datasets/kgbb3yn47p
- MM-Fit : https://mmfit.github.io/ et https://doi.org/10.5281/zenodo.7607736
- UI-PRMD : https://www.idahofallshighered.org/vakanski/ui-prmd.html
- Qualcomm QEVD : https://www.qualcomm.com/developer/software/qevd-dataset
- Free Exercise DB : https://github.com/michael-lemarec/free-exercise-db-api
- RepDB : https://github.com/RepDB/exercise-dataset
- wger : https://wger.de/en/software/api

Travail :
1. Vérifier licence, version, droits commerciaux, redistribution, entraînement et attribution de chaque ressource.
2. Classer : téléchargeable, API, inscription/accord, inaccessible, non autorisé.
3. Télécharger uniquement les sources autorisées et nécessaires. Commencer par CIQUAL, USDA ciblé et Mendeley si autorisé.
4. Créer scripts reproductibles avec reprise, logs, checksum et validation.
5. Conserver raw intact ; produire processed séparé.
6. Créer manifest par source, rapport de qualité et statistiques réelles.
7. Ne pas aspirer YouTube ni contourner restrictions.
8. Ne pas télécharger les gros datasets MM-Fit/OFF intégral sans validation du besoin, espace et accord.

Livrables : `docs/data/DATASET_CATALOG.md`, `DATASET_LICENSES.md`, `DATA_ACQUISITION_REPORT.md`, scripts sous `scripts/download_datasets/` et `scripts/prepare_datasets/`, manifests sous `data/manifests/`, tests de qualité.

Aucune feature UI/ML à développer dans cette phase. Si une source est inaccessible, explique précisément pourquoi et fournis les étapes manuelles légales. Ne prétends jamais avoir téléchargé un fichier absent. Arrête-toi.
