# PROMPT — PHASE 11 : STABILISATION ET VALIDATION RELEASE

Précondition : toutes les phases nécessaires sont approuvées.

Effectue une validation complète sans ajouter de nouvelle feature :
- format, analyze, tests unitaires/widgets/intégration ;
- build Android ; iOS seulement si le projet et l'environnement le permettent ;
- parcours par rôle et navigation ;
- migrations SQLite depuis les versions supportées ;
- permissions, consentement, export/suppression ;
- secrets et dépendances vulnérables ;
- réseau lent, offline, timeout, API indisponible ;
- performance, mémoire, démarrage et taille de build ;
- vidéos, assets 3D, fallback et cycle de vie ;
- analytics et cohérence des formules ;
- IA : jeux d'évaluation, quotas, garde-fous, coûts et latence ;
- sauvegardes/restauration et observabilité si configurées.

Ne marque aucun test comme réussi s'il n'a pas été exécuté. Liste les tests non réalisables et pourquoi. Crée `docs/release/RELEASE_READINESS_REPORT.md`, les résultats de commandes et les risques bloquants. Ne publie rien et ne déploie pas sans autorisation explicite. Arrête-toi.
