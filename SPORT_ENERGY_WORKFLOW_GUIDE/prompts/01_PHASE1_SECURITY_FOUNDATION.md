# PROMPT — PHASE 1 : SÉCURITÉ ET FONDATIONS P0

Précondition : Phase 0 approuvée. Lis le rapport d'audit et le cahier des charges.

Traite uniquement les risques P0/P1 approuvés :
- secrets exposés : confirmer leur présence sans afficher leur valeur ; recommander révocation/rotation ; retirer les secrets du code et de la documentation ; vérifier l'historique Git avec une procédure sûre ;
- données personnelles/santé : cartographier stockage, consentement, accès, export et suppression ;
- chiffrement local : comparer options compatibles et proposer migration sans perte ; ne pas chiffrer/migrer sans sauvegarde et plan approuvé ;
- validations IMC/mesures et erreurs critiques ;
- migrations SQLite et exceptions silencieuses ;
- base de tests et contrôles de secrets.

Ne choisis pas seul le backend. Présente une ADR comparant les options existantes et celles du cahier des charges (API dédiée ou plateforme gérée), coûts/maintenance/sécurité/compatibilité. Demande décision si nécessaire.

Un seul changement cohérent à la fois. Tests et rollback obligatoires. Ne commence pas l'acquisition de datasets ni les nouvelles features. Rapport `docs/reports/PHASE1_SECURITY_FOUNDATION_REPORT.md`. Arrête-toi.
