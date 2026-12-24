# Rapport LOT 1 — Préparation et sauvegarde (Phase 2)

**Branche** : `phase/2-fastapi-migration` (créée depuis `phase/1-security`)
**Statut** : terminé

## Actions réalisées

1. **Sauvegarde Phase 1 vérifiée** : `backups/phase1-2026-12-24T10-59-40-370Z`
   - Script réutilisable créé : `scripts/verify_backup.py` (taille, SHA-256, nombre de documents, total, cohérence `manifest.json`).
   - Résultat : `BACKUP OK - 10 collections, 5701 documents, tailles et SHA-256 conformes (2026-12-24T10:59:44.517Z)`.
2. **Base live contrôlée** (lecture seule) :
   - Atlas MongoDB `8.0.40-patch-1d3ae863dea`.
   - Collections : `exercises, feature_content, foods, meal_logs, password_resets, publication_comments, publications, sessions, users, videos, water_tracking`.
   - `password_resets` est transitoire (créée à l'exécution par la réinitialisation de mot de passe, vide en régime normal) ; les 10 autres collections sont couvertes par la sauvegarde.
3. **Collections et contrats API documentés** : `docs/phase-2/COLLECTIONS_AND_CONTRACTS.md`
   - 11 collections, champs et index (`ensureIndexes`).
   - 36 routes Express inventoriées avec méthode, auth, rôle, corps/query, réponses et codes d'erreur.
   - Règles transverses (JWT, `optionalAuth`, `requireRole`, rate limiting, format d'erreur, ownership).
   - Correspondance Flutter → API.
   - Constat : les modules « Coach et programmes » et « Nutritionniste et médecin » n'ont pas d'endpoint Express dédié (données locales SQLite Flutter + annuaire `/users/directory`) ; « Administration et statistiques » = `/health`, `/ml/report`, `/users*`.
4. **Dépendances et compatibilité** :
   - Node `v20.19.2` ; `mongodb@7.10.1` exige `node >=20.19.0` → compatible. Dernière version publiée `8.0.0` ; cible recommandée par l'advisory = `7.10.1`.
   - `npm audit --omit=dev` : 1 vulnérabilité **critical** dans `mongodb@6.12` (SRV validation, OIDC env confusion), correctif `7.10.1`.
   - Python `3.13.4` : `fastapi 0.115.0`, `pydantic 2.10.5`, `pymongo 4.20.3`, `uvicorn 0.32.0`, `starlette 0.38.6`, `pytest 8.4.2`, `httpx 0.28.1` opérationnels.
   - Manquants pour l'auth FastAPI (Lot 4 module 1) : `bcrypt`, `PyJWT`, `email-validator` → à installer dans le Lot 4 (requirements mis à jour).
5. **Services** : Express (:3000) et socle FastAPI (:8000) opérationnels, parité santé OK.

## Fichiers créés / modifiés

| Fichier | Nature |
|---|---|
| `scripts/verify_backup.py` | créé (vérification d'intégrité réutilisable) |
| `docs/phase-2/COLLECTIONS_AND_CONTRACTS.md` | créé |
| `docs/phase-2/LOT_1_REPORT.md` | créé |

## Tests exécutés

| Commande | Résultat |
|---|---|
| `python scripts/verify_backup.py backups/phase1-2026-12-24T10-59-40-370Z` | `BACKUP OK - 10 collections, 5701 documents, tailles et SHA-256 conformes` |
| Script lecture Atlas (`buildInfo`, `listCollections`) | `atlasVersion=8.0.40-patch-1d3ae863dea`, 11 collections listées |
| `npm view mongodb@7 version engines` | `7.10.1`, `node >=20.19.0` |
| `npm audit --omit=dev` | 1 critical (mongodb), fix `7.10.1` |
| Imports Python | versions ci-dessus, OK |

## Risques / points d'attention

- Aucun risque données : lot en lecture seule.
- Les modules 7 et 8 du Lot 4 n'ont pas de contrat HTTP existant à reproduire ; proposition : migrer l'annuaire/rôles et conserver les données locales Flutter, sans inventer d'API.
