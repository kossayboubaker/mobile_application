# MATRICE DE RELATION ENTRE LES DOCUMENTS

| Document | Rôle | Quand l'IDE le lit |
|---|---|---|
| Cahier des charges original | Besoins métier, sécurité, architecture, backlog, tests | Toutes les phases |
| Visual Transformation original | Direction visuelle, 3D, parcours, assets | Phases 9 et 10, audit initial |
| 3D PowerBI Analytics original | KPI, historique, graphiques par rôle | Phase 8 et redesign |
| Master Implementation Prompt | Vue d'ensemble IA/CV/données/3D/analytics | Toutes les phases |
| DATASET_SOURCES_RESEARCH | Sources et premières vérifications | Phase 2 |
| WORKFLOW_MASTER_PLAN | Ordre de travail et règles | Toutes les phases |
| DATASET_ACQUISITION_PLAYBOOK | Récupération, licences, nettoyage | Phase 2 |
| FEATURE_DEFINITION_OF_DONE | Critères communs de fin | Chaque feature |
| PHASE_TRACKER | Suivi et approbations | Chaque phase |
| Prompts 00–11 | Instructions d'exécution limitées à une phase | Un seul prompt à la fois |

## Clarification
Les documents de référence restent les spécifications. Les prompts ajoutés sont des commandes de travail séquencées. Si une règle se contredit, l'IDE doit signaler le conflit et attendre une décision plutôt que choisir silencieusement.
