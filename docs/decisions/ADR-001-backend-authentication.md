# ADR-001 — Backend et authentification

- **Statut :** orientation hybride choisie ; responsabilités et plan de migration à définir
- **Date :** 10 décembre 2026
- **Contexte :** l'application possède un stockage SQLite local et des intégrations Supabase optionnelles (client et Edge Functions), mais l'authentification actuelle est locale. Le client ne doit pas signer de jeton d'autorisation ni embarquer des clés IA privées.

## Options comparées

| Option | Éléments déjà présents | Sécurité potentielle | Coût / maintenance | Compatibilité et migrations |
|---|---|---|---|---|
| Supabase géré | `supabase_flutter`, initialisation conditionnelle, appels Edge Functions et repository de synchronisation existent | Peut fournir Auth/RLS et secrets serveur si correctement configuré ; les fonctions actuelles ne démontrent pas les contrôles d'accès nécessaires et doivent être revues | Démarrage rapide ; dépendance au service, quotas et tarification à confirmer selon les volumes | Réutilise les intégrations ; nécessite schéma SQL, migrations versionnées, RLS, stratégie de données locales et migration de comptes |
| API dédiée NestJS ou FastAPI + PostgreSQL | Non implémentée dans le dépôt | Contrôle détaillé de l'authentification, des politiques et des traitements ; charge de sécurisation et d'exploitation entièrement à assumer | Coût initial et maintenance ops plus élevés ; hébergement, mises à jour, surveillance, sauvegardes et astreinte | Nouveau backend et contrat API ; adaptation de Flutter et plan de migration des utilisateurs/données nécessaires |
| Firebase | Aucun SDK ni service Firebase observé | Auth/Rules disponibles, mais les règles doivent être conçues/testées ; ne rend pas les données locales chiffrées | Exploitation gérée, coûts d'usage et verrouillage fournisseur à évaluer | Introduit un fournisseur supplémentaire, sans avantage de réutilisation démontré dans ce dépôt |

## Recommandation initiale

Évaluer d'abord **Supabase géré**, car le dépôt l'utilise déjà pour les fonctions IA et la synchronisation, sous réserve d'un plan explicite incluant Supabase Auth, RLS testée, validation/quotas côté serveur, gestion des erreurs et migration des comptes. Cette recommandation n'est pas une autorisation de migrer et ne signifie pas que l'intégration actuelle est sécurisée.

Une API dédiée devient préférable si les exigences d'isolation, de conformité, d'intégration ou de maîtrise opérationnelle ne sont pas satisfaites par la plateforme gérée. Firebase n'est pas recommandé à ce stade, faute d'intégration existante.

## Orientation retenue par l'utilisateur

L'utilisateur a retenu une cible hybride **Supabase + API dédiée FastAPI**. Les responsabilités respectives (authentification, base de données/RLS, logique métier, IA, synchronisation) n'ont pas été précisées. Cette orientation ne constitue pas l'approbation d'un déploiement, d'une nouvelle dépendance, d'une migration de comptes ou d'un transfert de données.

## Décisions bloquantes

1. Définir précisément les responsabilités Supabase vs FastAPI, en particulier Auth/RLS, PostgreSQL, API métier, secrets IA et synchronisation.
2. Indiquer le pays de lancement et les exigences légales applicables.
3. Définir utilisateurs actifs attendus et budget backend/IA, nécessaires au dimensionnement ; ces informations ne sont pas encore fournies.
4. Approuver un plan séparé de migration des comptes/données avant le moindre changement de backend.

## Hors périmètre de cette ADR

Le choix du package de chiffrement SQLite et la migration de la base locale restent une décision séparée. Aucune base de production, clé fournisseur ou donnée utilisateur ne doit être déplacée dans le cadre de cette ADR.
