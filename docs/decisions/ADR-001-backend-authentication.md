# ADR-001 — Backend et authentification

- **Statut :** répartition hybride approuvée ; plan de migration à définir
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

L'utilisateur a retenu une cible hybride **Supabase + API dédiée FastAPI** et a confirmé le 23 décembre 2026 la répartition suivante :

- **Supabase Auth** : identité et sessions utilisateur.
- **Supabase Postgres/RLS** : données applicatives et autorisation par propriétaire/rôle.
- **Supabase Storage** : médias publiés et objets autorisés.
- **FastAPI** : traitements métier spécifiques qui justifient un service dédié ; ne pas dupliquer Auth ou les politiques RLS.
- **Supabase Edge Functions** : fonctions IA déjà intégrées, avec les clés fournisseurs conservées côté serveur.

Cette décision d'architecture n'autorise pas le déploiement, l'ajout automatique de dépendances, la migration de comptes locaux, le transfert de données utilisateur ou la modification de services distants. Ces opérations exigent un plan et une validation séparés.

Le 23 décembre 2026, l'utilisateur a confirmé que la cible actuelle est un
environnement de développement sans données locales réelles : les nouveaux
comptes de test utiliseront Supabase Auth et les anciennes bases SQLite restent
intactes, sans import automatique. Cette décision ne s'étend pas aux données de
production ou à un futur lancement.

## Décisions bloquantes

1. Définir le contrat et le mode de communication entre Flutter, Edge Functions et FastAPI, sans dupliquer les autorisations.
2. Indiquer le pays de lancement et les exigences légales applicables.
3. Définir utilisateurs actifs attendus et budget backend/IA, nécessaires au dimensionnement ; ces informations ne sont pas encore fournies.
4. Pour une future production, approuver un plan séparé de migration des comptes/données ; aucun transfert n'est requis pour l'environnement de développement actuel.

## Hors périmètre de cette ADR

Le choix du package de chiffrement SQLite et la migration de la base locale restent une décision séparée. Aucune base de production, clé fournisseur ou donnée utilisateur ne doit être déplacée dans le cadre de cette ADR.
