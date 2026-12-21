# SPORT ENERGY — GUIDE DE DÉMARRAGE ET WORKFLOW ANTIGRAVITY

Version 1.0 — Guide d'orchestration des documents existants et des nouvelles missions.

## À quoi sert ce pack ?

Ce pack ne remplace PAS les trois documents de référence déjà présents dans ton projet. Il les relie dans un ordre de travail unique et ajoute les éléments qui manquaient : ordre d'exécution, règles de validation, acquisition réelle des datasets, prompts indépendants par phase, livrables et critères d'arrêt.

**Règle principale : une seule phase à la fois.** Tu colles un prompt, tu laisses Antigravity terminer, tu vérifies son rapport, tu approuves explicitement, puis seulement tu passes au prompt suivant.

## 1. Les trois documents de référence à conserver

Place les trois fichiers originaux dans `docs/reference/` (ou conserve leur emplacement actuel et adapte les chemins dans Antigravity) :

1. `Cahier des charges — Sport Energy (audit, IA, scalabilité, nouvelles features).md`
   - Source de vérité pour les exigences métier, la sécurité, l'architecture, l'IA, les tests, le backlog et les contraintes.
2. `SPORT_ENERGY_VISUAL_TRANSFORMATION.md`
   - Référence pour le redesign Flutter, le style Premium Athletic Dark, la 3D, les assets et la préservation des parcours existants.
3. `SPORT_ENERGY_3D_POWERBI_ANALYTICS_PROMPT.md`
   - Référence pour les KPI, historiques, graphiques et analytics adaptés à chacun des quatre rôles.

Ne modifie pas silencieusement ces fichiers. Si une décision change, ajoute-la dans `docs/decisions/` et indique précisément quelle exigence est remplacée.

## 2. Documents complémentaires déjà créés

- `SPORT_ENERGY_MASTER_AI_CV_IMPLEMENTATION_PROMPT.md` : synthèse technique globale IA/CV/datasets/analytics/3D.
- `DATASET_SOURCES_RESEARCH.md` : catalogue initial des sources et avertissements de licence.
- Le présent pack : orchestration et prompts d'exécution.

Le Master Prompt est un document de cadrage global, **pas un prompt à exécuter intégralement en une fois**. Les prompts de `prompts/` commandent les missions séquentielles.

## 3. Installation dans le projet

Copie le contenu du ZIP dans le dépôt Sport Energy. Structure recommandée :

```text
sport_energy/
├── docs/
│   ├── reference/
│   │   ├── Cahier des charges — Sport Energy (audit, IA, scalabilité, nouvelles features).md
│   │   ├── SPORT_ENERGY_VISUAL_TRANSFORMATION.md
│   │   └── SPORT_ENERGY_3D_POWERBI_ANALYTICS_PROMPT.md
│   ├── workflow/
│   │   ├── README_START_HERE.md
│   │   ├── WORKFLOW_MASTER_PLAN.md
│   │   ├── DATASET_ACQUISITION_PLAYBOOK.md
│   │   ├── FEATURE_DEFINITION_OF_DONE.md
│   │   └── PHASE_TRACKER.md
│   ├── prompts/
│   │   ├── 00_PHASE0_AUDIT.md
│   │   ├── 01_PHASE1_SECURITY_FOUNDATION.md
│   │   ├── 02_PHASE2_DATA_ACQUISITION.md
│   │   ├── 03_PHASE3_NUTRITION_DATA.md
│   │   ├── 04_PHASE4_EXERCISE_LIBRARY.md
│   │   ├── 05_PHASE5_COMPUTER_VISION_MVP.md
│   │   ├── 06_PHASE6_AI_RAG.md
│   │   ├── 07_PHASE7_ADAPTIVE_COACH.md
│   │   ├── 08_PHASE8_ANALYTICS.md
│   │   ├── 09_PHASE9_3D_EXPERIENCE.md
│   │   ├── 10_PHASE10_VISUAL_REDESIGN.md
│   │   └── 11_PHASE11_RELEASE_VALIDATION.md
│   └── decisions/
├── data/
│   ├── raw/
│   ├── processed/
│   ├── annotations/
│   ├── external/
│   └── manifests/
└── scripts/
    ├── download_datasets/
    └── prepare_datasets/
```

Tu peux garder les noms de dossiers existants si ton dépôt a déjà une convention. Ne déplace pas de fichiers de code pour suivre ce schéma sans audit.

## 4. Ce que tu fais maintenant — dans cet ordre

1. Fais une sauvegarde ou un commit Git de l'état actuel.
2. Copie ce pack dans le projet.
3. Vérifie que les trois documents de référence et le Master Prompt sont accessibles à Antigravity.
4. Ouvre le dépôt racine dans Antigravity.
5. Colle uniquement le contenu de `prompts/00_PHASE0_AUDIT.md`.
6. Attends les rapports. Ne lui demande pas de télécharger des datasets ni de coder des fonctionnalités pendant l'audit.
7. Lis les rapports avec moi si tu veux. Après validation, donne le prompt de phase 1.
8. Continue ensuite strictement dans l'ordre du tracker.

## 5. Règle d'approbation

À la fin de chaque prompt, Antigravity doit s'arrêter et attendre ton approbation. Tu peux lui répondre :

`PHASE APPROVED — passe uniquement à la phase suivante indiquée dans docs/workflow/PHASE_TRACKER.md. Ne lance aucune autre phase.`

Si le rapport est incomplet :

`PHASE NOT APPROVED — complète uniquement les éléments manquants de cette phase. Ne commence pas la suivante.`

## 6. Très important : données réelles

Les CSV `*_template.csv` de l'ancien kit sont des modèles de colonnes, pas des datasets. Ils ne doivent jamais être présentés comme des données réelles.

Un dataset est accepté uniquement si Antigravity fournit :
- URL et source exacte ;
- version/date ;
- licence et conditions ;
- preuve de téléchargement (fichier, taille, checksum) ou preuve d'accès API ;
- nombre de lignes/éléments réellement inspectés ;
- rapport de qualité ;
- procédure de mise à jour ;
- attribution requise.

Les datasets volumineux, soumis à inscription ou soumis à accord doivent être signalés comme tels. Ne pas contourner les conditions d'accès.

## 7. Prompt de démarrage minimal

Après avoir copié le pack et les documents de référence, colle seulement ce texte :

> Lis `docs/workflow/README_START_HERE.md`, `docs/workflow/WORKFLOW_MASTER_PLAN.md`, les trois documents originaux de référence, le Master Implementation Prompt et le catalogue de sources de datasets. Respecte strictement l'ordre du workflow. Pour le moment, exécute uniquement `docs/prompts/00_PHASE0_AUDIT.md`. N'effectue aucun téléchargement, aucune modification de code, aucune migration et aucune nouvelle fonctionnalité avant mon approbation du rapport de Phase 0. À la fin, arrête-toi et présente les preuves et les livrables demandés.

## 8. Ce que ce pack ne fait pas

Il ne prétend pas que les datasets ont déjà été téléchargés. Il ne choisit pas arbitrairement un backend, un fournisseur IA, un modèle de pose ou une licence. Ces choix doivent être justifiés par l'audit, la compatibilité du dépôt et les conditions des sources.
