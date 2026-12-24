# Rapport LOT 2 — Mise à jour du pilote MongoDB 6.x → 7.x (Phase 2)

**Branche** : `phase/2-fastapi-migration`
**Statut** : terminé, tous les tests critiques au vert

## 1. Étude des breaking changes (driver Node mongodb 7.0.0)

Relevé depuis `HISTORY.md` officiel (tag `v7.10.1`) :

| Changement 7.0.0 | Impact Sport Energy |
|---|---|
| Support Node 16 et 18 supprimé | Sans impact : Node local `v20.19.2` (`engines >= 20.19.0`) |
| BSON passé en v7 | Vérifié : `BSON.EJSON.stringify/parse(..., { relaxed: false })` de `backup.js` fonctionnel |
| Taille de lot par défaut des curseurs (1000) supprimée | Sans impact : tous les `find()` sont bornés par `.limit()` ou ramènent de petits ensembles |
| `cursor.stream()` transform supprimé | Non utilisé dans `server/src` |
| Options `noResponse`, `MONGODB-CR`, support AWS URI/options supprimés | Non utilisés ; Atlas utilise SCRAM-SHA-256 |
| Serveur minimum 4.4 / wire version 9 (7.6) | Atlas `8.0.40-patch-1d3ae863dea` : très au-dessus |
| Divers renommages internes (pool, crypto, `timeoutMS` déprécié en 7.8) | Non utilisés par notre code |

API réellement utilisées par `server/src` (grep exhaustif) : `MongoClient`, `db.command`, `listCollections`, `createIndex` (spec + options), `find/findOne` avec `sort/skip/limit/toArray`, `countDocuments`, `insertOne`, `insertMany` indirect, `updateOne` (upsert), `bulkWrite({ordered:false})`, `findOneAndUpdate` (`returnDocument: 'after'`), `deleteOne/deleteMany`, `ObjectId`, `BSON.EJSON`. Toutes couvertes par la sonde.

## 2. Sonde de compatibilité isolée

- Environnement isolé : `%TEMP%/mongodb7-check` (driver `7.10.1`, 12 paquets), aucune dépendance partagée avec `server/`.
- Script : `probe.js` — se connecte à Atlas via `server/src/config.js` (identifiants lus dans `server/.env`, jamais affichés), crée une collection temporaire `__probe_mongodb7`, exécute les opérations ci-dessus, puis supprime tout (`deleteMany` + `drop`).
- Résultat : **`PROBE OK - 16/16 contrôles`** (ping, version Atlas, createIndex, insertOne/ObjectId, findOne, ObjectId.isValid, findOneAndUpdate after + cas absence → `null`, updateOne upsert, bulkWrite unordered, find/sort/skip/limit, countDocuments, EJSON aller-retour `relaxed:false`, listCollections, deleteMany).
- Contrôle final : la collection `__probe_mongodb7` n'existe plus (11 collections listées).

## 3. Mise à jour du serveur Express

- `server/package.json` : `"mongodb": "^6.12.0"` → `"^7.10.1"`.
- `npm install` : `changed 7 packages` ; `npm ls mongodb` → `mongodb@7.10.1`.
- `npm audit --omit=dev` : **`found 0 vulnerabilities`** (la vulnérabilité critical de `6.12` est corrigée).
- Aucune modification de code applicatif nécessaire (`server/src/*.js` inchangés).
- Express redémarré sur le port 3000 ; FastAPI (port 8000) inchangé.

## 4. Tests exécutés et résultats bruts

| Commande | Résultat |
|---|---|
| `node probe.js` (env isolé, mongodb 7.10.1) | `PROBE OK - 16/16 contrôles` |
| `npm audit --omit=dev` (après upgrade) | `found 0 vulnerabilities` |
| `npm run smoke` (serveur redémarré) | `Smoke tests: 33/33 passed` |
| `npm run security:test` (serveur redémarré) | `Security tests: 37 passed, 0 failed` |
| `python backend/scripts/parity_check.py` | `PARITY OK - collections {"exercises": 958, "foods": 3554, "videos": 120, "publications": 0, "users": 10, "featureContent": 1039}` |
| `python -m pytest backend/tests -q` | `6 passed in 0.74s` |
| `python scripts/verify_backup.py backups/phase1-2026-12-24T11-22-24-547Z` (sauvegarde créée avec le driver 7) | `BACKUP OK - 11 collections, 5707 documents, tailles et SHA-256 conformes` |

### Données

- Catalogue identique à la référence Phase 1 : `exercises=958`, `foods=3554`, `videos=120`, `feature_content=1039`, `users=10`, `publications=0`.
- Écritures santé : `meal_logs` 9→11, `sessions` 2→4, `water_tracking` 9→11 (ajouts issus des tests de fumée/sécurité et du test réel téléphone de Phase 1 ; aucune suppression). Collections : 11 (dont `password_resets`, vide).
- Nouvelle sauvegarde post-upgrade (driver 7) : `backups/phase1-2026-12-24T11-22-24-547Z`, ignorée par Git.

## 5. Fichiers modifiés

| Fichier | Nature |
|---|---|
| `server/package.json` | `mongodb` → `^7.10.1` |
| `server/package-lock.json` | régénéré (mongodb 7.10.1 + bson 7 + dépendances) |
| `docs/phase-2/LOT_2_REPORT.md` | créé |

## 6. Plan de rollback

1. `git revert <commit du Lot 2>` (restaure `package.json` et `package-lock.json` à `mongodb@^6.12.0`).
2. `cd server && npm ci` (réinstalle exactement l'arbre 6.x verrouillé).
3. Redémarrer Express ; relancer `npm run smoke` (33) et `npm run security:test` (37).
4. Aucune migration de données ni de schéma : le rollback est purement logiciel. La sauvegarde `backups/phase1-2026-12-24T11-22-24-547Z` couvre l'état post-upgrade en cas de besoin.

## 7. Risques / points d'attention

- La vulnérabilité critique `mongodb@6.12` est éliminée (`npm audit` 0).
- La sonde a été exécutée sur la base live avec une collection temporaire supprimée immédiatement (vérifié par `listCollections`).
- Le paquet `mongodb@8.0.0` existe (tag `latest`) mais n'est pas la cible de l'advisory ; `7.10.1` est retenu (recommandation audit, supporté, minimum Node respecté).
