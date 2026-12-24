# MIGRATION_GAP_ANALYSIS — Sport Energy (Phase 0)

**Date :** 2026-12-24 — **Mode :** lecture seule — aucune migration lancée.
**Objet :** écart entre l'état réel constaté (`AUDIT_CURRENT_STATE.md`) et l'architecture cible du cahier des charges (`SPORT_ENERGY_MASTER_SPEC.md` v2.0) : Flutter + **Python FastAPI** + MongoDB Atlas.

---

## 1. État réel vs cible

| Couche | Réel (2026-12-24) | Cible spec | Écart |
|---|---|---|---|
| Mobile | Flutter 3.50.1, Provider, SQLite v13, `MongoApiService`, ML Kit natif Android | Flutter + cache/offline SQLite + secure storage + client REST/SSE | Secure storage, SSE, FCM, refresh token absents |
| Backend | **Node.js Express 4** (`server/`) + driver `mongodb` 6.12 | **Python FastAPI** + PyMongo Async, Pydantic, `/api/v1` | **Backend différent** ; pas de `/api/v1`, pas d'OpenAPI, pas de validation Pydantic |
| Base centrale | **MongoDB Atlas** `sport_energy` (déjà migrée, seedée) | MongoDB Atlas | ✅ Base déjà cible ; il reste à migrer l'API |
| Ancien backend | Supabase retiré du code ; résidus `.env` racine / `.vscode` / `.agents` | Ne retirer qu'après validation | Nettoyage documentaire à faire |
| Cache local | SQLite v13 source de vérité pour workouts, équipes, mesures, feedback, eau, séances complétées locales | SQLite cache/offline | À terme : MongoDB source centrale, SQLite miroir/offline |
| IA | RAG local + OpenRouter (crédits épuisés) | FastAPI + RAG versionné + quotas + cache | Quotas par utilisateur, feedback, corpus versionné |
| ML | Classifieur vidéo Random Forest 36 % (research) | Baseline statistique progression 6/12 mois + intervalles | Modèle de progression entièrement absent |
| CV | ML Kit natif Android (squat/curl) + règles biomécaniques Dart | MediaPipe/benchmark + règles validées coach, local-first | Validation réelle, 3 autres exercices, métriques latence/FPS |
| 3D | Canvas procédural 2.5D + `model_viewer_plus` sans GLB | GLB anatomie + meshes nommés + mapping muscles/exercices | **Aucun GLB** dans le dépôt |
| DevOps | CI scan secrets uniquement | Tests API/sécurité/migration/charge, observabilité | CI étendue à faire |

**Décision requise du propriétaire (Q1)** : faut-il réellement construire un backend **FastAPI** en plus/en remplacement de l'Express existant, ou **acter l'architecture Express + MongoDB** (déjà fonctionnelle, testée) et mettre à jour le cahier des charges ? Le reste du plan ci-dessous décrit la voie FastAPI conforme, mais signale les points où Express peut être conservé.

---

## 2. Ce qui existe déjà et peut être réutilisé

- **Base MongoDB Atlas déjà migrée et seedée** : `exercises` 958, `foods` 3554, `videos` 120, `feature_content` 1039, `users` 10. Le schéma de catalogue/nutrition est exploitable tel quel.
- **Contrats d'API stables** (`/api/exercises`, `/api/videos`, `/api/feature-content`, `/api/foods`, `/api/auth/*`, `/api/users/*`, `/api/publications/*`, `/api/sessions`, `/api/meals`, `/api/water`, `/api/ai/*`, `/api/nutrition/*`, `/api/health`, `/api/ml/report`) : un backend FastAPI peut les réimplémenter à l'identique sous `/api/v1` puis `/api` (compatibilité) ; Flutter ne voit que `MongoApiService` (URL de base configurable).
- **Modèle de rôles** normalisé côté serveur (`Athlete`, `Coach`, `Nutritionniste`, `Doctor`, `Administrator/Admin/Superuser`, + rôles assignables).
- **Pipeline données** (`scripts/`) et artefacts (`data/processed/*`) : indépendants du backend.
- **Tests Flutter** : 136 verts, à conserver comme filet de non-régression.

---

## 3. Mapping SQLite local → MongoDB (cible §12)

| SQLite v13 (table) | Rôle actuel | Collection Mongo cible | Stratégie |
|---|---|---|---|
| `users` | utilisateurs locaux (auth locale offline) | `users` | Déjà présent côté Mongo ; le local devient cache (lecture seule hors-ligne) |
| `workouts`, `exercises` | programmes/séances locales | `training_programs`, `exercise_catalog`/`exercises` | Exporter workouts → `training_programs` ; exercices déjà dans Mongo |
| `program_assignments` | assignations coach | `program_assignments` | Export avec ids stables |
| `training_programs` | programmes coach | `training_programs` | Fusionner avec workouts (champs `coachId`, `goal`, `schedule`) |
| `coach_athletes` | relation coach/athlète | `coach_athletes` (ou relation dans `professional_profiles`) | Export + validation consentement |
| `coach_notes` | notes | `audit_logs`/`coach_notes` | Export |
| `teams` | équipes | `teams` | Export |
| `meals`, `meal_assignments` | repas/plan | `meal_plans`, `meal_entries` | Mapping à définir (2 collections) |
| `water_tracking` | eau | `hydration_logs` | Déjà écrit côté Mongo (`water_tracking`) |
| `body_measurements` | mesures | `body_measurements` | Export avec `measuredAt`, `unit`, `source`, `isValidated` |
| `rpe_sessions` | RPE | `workout_sessions` (RPE) | Export |
| `pain_reports` | douleur | `body_measurements`/`medical_reports` (à définir, données santé sensibles + consentement) | Décision schéma requise |
| `completed_sessions_local` | séances finies (sync) | `workout_sessions` | Déjà envoyé partiellement vers `sessions` ; unifier schéma |
| `pose_sessions` | séances CV | `pose_sessions` | Export avec `consentRef`, `modelVersion` |
| `meal_analyses` | analyses repas | `meal_analyses` | Export (source, aliments, fourchette) |

### Collections Mongo déjà utilisées hors spec à conserver/renommer
- `sessions` → à unifier avec `workout_sessions`.
- `meal_logs` → à unifier avec `meal_analyses`.
- `water_tracking` → `hydration_logs` (ou conserver).
- `publication_comments` → `chat_*` ? non : conserver avec `publications` (hors liste spec mais fonctionnel).
- `password_resets` → conserver (documents temporaires).

---

## 4. Stratégie de migration sans perte (à exécuter en Phase 2 après approbation)

1. **Sauvegarde** : export mongodump de `sport_energy` (ou `mongoexport` par collection) + copie des bases SQLite des appareils (base locale de dev/test). Checksums SHA-256 des fichiers exportés.
2. **Gel bidon** : pendant la migration, l'API actuelle reste en service ; les nouveaux writes sont capturés (journal) ou le trafic de test est suspendu.
3. **Phase A — parité API (façade)** : nouveau backend FastAPI exposant d'abord les routes **en lecture** sous `/api/v1` sur les mêmes collections Mongo :
   - `/api/v1/health`, `/api/v1/exercises`, `/api/v1/videos`, `/api/v1/feature-content`, `/api/v1/foods`, `/api/v1/ml/report` ;
   - tests : comparer les réponses JSON (nombre d'éléments, clés, échantillons) avec l'API Express → rapport de parité.
4. **Phase B — auth & users** : JWT (HS256/RS256), bcrypt/Argon2id, routes `/api/v1/auth/*`, `/api/v1/users/*`, validation Pydantic, RBAC + ownership. Vérifier qu'un hash bcrypt créé par `bcryptjs` se vérifie côté Python (bcrypt est compatible ; sinon double vérification/upgrade au login). JWT émis par l'un rejeté par l'autre → prévoir une fenêtre où un seul émetteur est actif.
5. **Phase C — écritures santé avec ownership** : `/api/v1/sessions|meals|water` avec `requireAuth` + propriété (corrige l'IDOR), puis bascule du client Flutter (`MONGO_API_URL` ou version d'API) avec feature flag.
6. **Phase D — collections cibles** : créer les collections manquantes (`workout_sessions`, `body_measurements`, `program_assignments`, `consents`, `notifications`, …) et **migrer les données SQLite** des appareils :
   - script d'export idempotent (SQLite → JSON par lot), clé d'idempotence = `(_id stable)` ou `id` existant ;
   - reprise par curseur, batchs de 500, log de progression ;
   - rapport de comptage avant/après, checksums, échantillons (10 par table) contrôlés manuellement ;
   - `upsert` uniquement, aucun `delete` pendant la migration.
7. **Phase E — coexistence** : Express et FastAPI partagent la même base avec des préfixes distincts ; le client bascule par flag ; aucune écriture concurrente sur les mêmes documents pendant la bascule (fenêtre courte, ou verrou applicatif).
8. **Phase F — validation & retrait** : tests de non-régression API + Flutter, rollback testé (retour au flag Express), puis seulement retrait de l'ancien système et nettoyage (`data/raw` etc. non concernés).

### Rollback
- Avant chaque lot : snapshot/export daté.
- Retour d'URL côté client via `--dart-define` (aucun rebuild de logique).
- Script de rollback par lot : suppression des documents créés avec un marqueur `migrationBatchId` (jamais de suppression aveugle de documents préexistants).

---

## 5. Écarts fonctionnels par phase du cahier des charges

| Phase spec | État actuel | Travail restant (résumé) |
|---|---|---|
| 0 Audit | ✅ ce rapport + 6 autres livrables | — |
| 1 Données réelles | Partiel : CIQUAL, FED, wger, vidéos déjà acquis/traités ; licences documentées | Vérifier notice CIQUAL exacte, registre finalisé (fait), ne pas télécharger QEVD/Mendeley (droits), décider USDA/OFF |
| 2 FastAPI + migration | Mongo ✅ / FastAPI ❌ / Express ✅ | Décision Q1 ; parité API ; fix IDOR ; tests |
| 3 Profil intelligent + moteur de programme | Profil basique ; programmes coach uniquement | Onboarding, niveau/objectifs, règles déterministes, versioning |
| 4 Nutrition & plans | CIQUAL sourcé, analyse manuelle, plats curatés, plan repas local | Plans journaliers/hebdo, listes de courses, adhérence, validation nutritionniste |
| 5 Vidéos & anatomie 3D | Lecteur vidéo ✅, 120 vidéos CC-BY-SA ; 3D procédurale sans GLB | Modèle GLB + meshes nommés + mapping + fallback ; provenance média complète ; sous-titres |
| 6 Computer Vision MVP | ML Kit squat/curl + règles Dart ✅ (MVP) | Benchmarks, tests multi-personnes, 3 exercices suppl., métriques latence |
| 7 AI Coach / RAG | RAG local + garde-fou ✅ ; LLM bloqué (402) | Quotas par utilisateur, cache, feedback, personnalisation consentie, citations |
| 8 ML progression 6/12 mois | Absent ; classifieur vidéo 36 % (research) | Baseline statistique (tendance/régression robuste), intervalles, validation temporelle |
| 9 Planning/absences/SSE/push/SMTP/n8n | Absent | États de séance, rappels, SSE, FCM, SMTP, inbox ; n8n optionnel |
| 10 Analytics Power BI | BI par rôle présent (nutritionniste, docteur, coach, athlète, admin) | Dictionnaire KPI (formule/source/limites), filtres période, « pas assez de données » |
| 11 Compétitions & professionnels | Rôle Doctor ✅ ; pas de compétitions/rendez-vous | Espace compétition, calendrier, vérification pros, partage contrôlé |
| 12 Freemium / paiement | UI + `[DEMO]` | Définir quotas, sandbox, validation backend, webhooks idempotents |
| 13 Stabilisation / release | analyze 0, 136 tests, build OK | Tests intégration/API/sécurité/charge, release signing, observabilité, accessibilité |

---

## 6. Risques de migration

| Risque | Impact | Mitigation |
|---|---|---|
| Divergence bcryptjs ↔ Python bcrypt (préfixes/prehash) | Login cassé | Tests croisés hash/verify avant bascule ; migration douce au login |
| JWT émis par deux backends (secrets/durées différents) | Sessions invalidées ou confiance croisée | Un seul émetteur actif par fenêtre ; secret partagé uniquement si nécessaire |
| Double écriture SQLite locale + Mongo (séances, eau) | Doublons/incohérences | Unifier la source de vérité (`workout_sessions`, `hydration_logs`), idempotence par `id` |
| Données santé dans Mongo sans ownership | Fuite | Corriger l'IDOR avant toute migration de mesures/pain reports |
| Perte de données locales non synchronisées | Perte définitive | Export device avant mise à jour majeure ; migration SQLite v13 → v14 locale |
| `node_modules` dans Git | Difficile à nettoyer/rollback | Commit isolé, `git rm --cached`, vérifier build `npm ci` |
| Modèle ML 36 % présenté comme fiable | Décision produit erronée | Étiqueter research/démo ; ne pas exposer un score décisionnel |
| GLB 3D absent | Spec §5 non satisfaite | Ne pas simuler ; ajouter un vrai asset licencié + fallback 2D |

---

## 7. Décisions requises du propriétaire avant Phase 1/2

1. **Backend** : construire FastAPI (conforme spec) ou conserver/activer Express + mettre à jour la spec ? (Recommandation : si l'objectif est la conformité au cahier des charges, FastAPI en **façade progressive** sur la même base ; sinon amender la spec.)
2. **Correctifs sécurité P0/P1** : autoriser un lot « Phase 1 – sécurité » avant toute nouvelle fonctionnalité ?
3. **OpenRouter** : ajouter des crédits (LLM + vision photo) ou assumer le mode local déterministe (RAG, CIQUAL, vision manuelle) ?
4. **Données** : ajouter USDA/OFF ? Télécharger Mendeley/MM-Fit/QEVD ? (Recommandation : non pour QEVD — licence non commerciale ; Mendeley/MM-Fit bloqués en attente des droits à l'image.)
5. **3D** : acquérir/créer un modèle GLB anatomique au format et licence validés (budget/licence) ou conserver le rendu procédural actuel en le présentant comme « vue 2D/2.5D » ?
6. **Périmètre des comptes démo** : conserver les 10 comptes seedés uniquement en démo, ou les retirer de la base courante ?
7. **Branche Git** : créer une branche `phase/0-audit` et commiter ces 7 documents (non fait en Phase 0 pour respecter « aucune modification hors rapports » et l'usage de ne pas commiter sans demande).

---

## 8. Conclusion

L'application est **fonctionnelle et testée** sur le périmètre existant (Flutter + Express/MongoDB + CV ML Kit + IA locale sourcée), mais **l'architecture cible FastAPI n'est pas commencée** et plusieurs exigences structurantes du cahier des charges sont absentes (onboarding/moteur de programme, planning/notifications, ML longitudinal, GLB 3D, paiement réel, consentements). La base MongoDB étant déjà centrale, la migration la plus sûre consiste à **corriger d'abord les P0**, puis à bâtir une **façade FastAPI progressive** sur les mêmes collections avec parité testée, avant de déplacer les écritures.
