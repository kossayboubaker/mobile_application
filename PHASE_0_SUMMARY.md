# PHASE_0_SUMMARY — Sport Energy (Phase 0)

**Date :** 2026-12-24 — **Branche :** `phase/complete-remaining-work` (HEAD `e89ba8e`) — **Mode :** lecture seule.
**Références :** `SPORT_ENERGY_MASTER_SPEC.md` (v2.0), `PROMPT_IDE_SPORT_ENERGY.md`, rapports détaillés de la Phase 0 (listés ci-dessous).

---

## 1. Résumé exécutif

L'application **Sport Energy** existe, est **compilable et testée** sur le périmètre actuel : `flutter analyze` → 0 problème, `flutter test` → 136/136 verts, `flutter build apk --debug` → OK, API `GET /api/health` → `ok:true, dbConnected:true`. Les parcours par rôle (athlète, coach, nutritionniste, docteur, administrateur) ont été testés sur téléphone Android réel les 2026-12-23/24 : authentification, séances/programmes, création de programme coach avec sélecteur bibliothèque, CV pose ML Kit (squat/curl), IA locale sourcée, analyse repas CIQUAL, vidéos, profils/stats, dashboards BI.

Cependant, l'**architecture réelle diffère de la cible du cahier des charges** : le backend actif est **Node.js/Express + MongoDB Atlas** (`server/`), aucun code **FastAPI/Python** n'existe, Supabase a été retiré mais des résidus subsistent. La base MongoDB Atlas `sport_energy` est déjà migrée et seedée (`exercises` 958, `foods` 3554, `videos` 120, `feature_content` 1039, `users` 10). Le cache/stockage local SQLite v13 reste source de vérité pour plusieurs domaines (workouts, équipes, mesures, feedback, eau, séances complétées locales).

**Bloquants de sécurité (P0)** :
1. **IDOR** sur `/api/sessions`, `/api/meals`, `/api/water` : `athleteId`/`userId` acceptés du client sans authentification ni contrôle de propriété (données de santé exposées).
2. **`server/node_modules/` versionné dans Git** (1 337 fichiers suivis sur 1 803).

**Écarts produit majeurs** : pas de FastAPI, pas de GLB anatomique 3D (canvas procédural 2.5D sans mesh nommé), ML de progression 6/12 mois absent, ML vidéo 36,4 % (research-only), planning/SSE/push/SMTP/n8n absents, compétitions/rendez-vous absents, paiement simulé `[DEMO]`, consentements non structurés, OpenRouter en HTTP 402 (crédits épuisés → fallback local déterministe).

**Phase 0 complétée** : 7 livrables documentaires créés, **aucun code, dépendance, asset, base ni configuration modifié**.

---

## 2. Priorisation P0 / P1 / P2 / P3

### P0 — Sécurité / perte de données
1. Corriger l'IDOR `/api/sessions`, `/api/meals`, `/api/water` : `requireAuth` obligatoire, `userId`/`athleteId` forcé depuis `req.user.idUtilisateur`, accès pro uniquement via relation vérifiée + consentement, tests d'autorisation.
2. Retirer `server/node_modules/` du suivi Git (`node_modules/` dans `.gitignore`, `git rm -r --cached`, `npm ci` reproductible).

### P1 — Blocages fonctionnels / sécurité
3. CORS restreint (liste blanche / désactivation mobile) + `helmet`.
4. Rate limiting sur `/api/auth/*` (login, register, forgot/reset) et `/api/users/*` (+ limiteur global).
5. Supprimer le secret JWT de repli (`sport-energy-dev-secret-change-me`) : échec au démarrage si absent ; tokens courts ou refresh.
6. Ne plus imprimer le jeton de reset dans les logs ; intégrer SMTP ou désactiver le flux.
7. Protéger `/media/processed` (modèles `.joblib`, rapports ML/catalogues internes actuellement publics).
8. Persister le jeton Flutter dans `flutter_secure_storage` (actuellement mémoire seulement ; SQLite local en clair).
9. Séparer seed démo / seed catalogue ; comptes démo à mot de passe par défaut désactivables.
10. Compléter `create_program_page.dart` (2 TODO) ou le retirer du routage.
11. Trancher OpenRouter (crédits) vs mode local déterministe ; consentements photo/caméra structurés.

### P2 — Architecture / performance
12. Trancher la cible backend : **FastAPI conforme** (façade progressive sur MongoDB) ou **acter Express + amender la spec** (Q1).
13. Modèle 3D GLB anatomique + meshes nommés + mapping muscles/exercices ; sous-titres vidéo.
14. Consentements versionnés, audit logs serveur, export/suppression compte.
15. Nettoyage legacy : `.env` racine obsolète, `.env.example` Supabase, `.vscode/settings.json`, `groq_service.dart`, fiche exercice doublon, label Android `projetmobile`.
16. Améliorer ou cantonner au research-only le classifieur ML vidéo (36,4 %).
17. Ajouter `NSCameraUsageDescription` si iOS ciblé.

### P3 — Améliorations
18. i18n, accessibilité, cache hors-ligne vidéos (droits), OpenAPI, tests d'intégration/charge, observabilité.

---

## 3. Architecture réelle et architecture cible

| Aspect | Réel constaté | Cible spec v2.0 |
|---|---|---|
| Mobile | Flutter 3.50.1, Provider, SQLite v13, ML Kit natif Android, `MongoApiService` (JWT en mémoire) | Flutter + cache/offline SQLite + secure storage + REST/SSE + FCM |
| Backend | **Node.js Express 4 + driver `mongodb` 6.12**, routes `/api/*` | **Python FastAPI + PyMongo Async + Pydantic + `/api/v1`** |
| Base | **MongoDB Atlas `sport_energy`** (seedée) | MongoDB Atlas (cible déjà atteinte pour la base) |
| Auth | bcryptjs + JWT HS256 ; `requireAuth`/`requireRole` sur `/users/*` ; **absent** sur sessions/meals/water | JWT court + refresh, RBAC + ownership, consentements |
| IA | RAG local sourcé + OpenRouter (402) | FastAPI, RAG versionné, quotas, cache, feedback |
| CV | ML Kit natif (squat, curl) + règles Dart | Benchmark règles validées, 3 exercices suppl., métriques |
| 3D | Canvas procédural 2.5D + `model_viewer_plus` sans GLB | GLB anatomique, meshes nommés, mapping |
| CI/CD | Scan de secrets uniquement (`.github/workflows/secret-scan.yml`) | Tests API/sécurité/migration/charge + observabilité |

Schéma réel simplifié : Flutter (UI par rôle + Provider + RouteGuard) → SQLite v13 local (17 tables) + `MongoApiService` HTTP/JWT → Express (`server.js`, `routes.js`, `auth.js`, `db.js`, `ai.js`, `config.js`, `seed.js`) → MongoDB Atlas ; ML Kit via `MethodChannel('sport_energy/camera_pose')` (`MainActivity.kt`).

---

## 4. Matrice des fonctionnalités (synthèse)

| Domaine | État | Preuve |
|---|---|---|
| Auth locale + API JWT, rôles, RouteGuard | working | tel. + tests |
| Mot de passe oublié/reset | partial | pas d'e-mail, jeton loggé en dev |
| Persistance session (token) | partial | mémoire uniquement, pas de secure storage |
| Athlète : dashboard, séances, progression, profil | working | tel. + tests |
| Catalogue exercices 958 + vidéos 120 | working | tel. + tests |
| CV pose (squat, curl) | working (MVP) | tel. ; push-up/shoulder press absents |
| IA Ask Me Gym | partial | RAG local OK ; OpenRouter 402 |
| Nutrition CIQUAL / analyse photo / code-barres | working / partial | flux manuel sourcé OK ; vision 402 ; OFF API |
| Coach (programmes, équipe, assignation) | working | tel. ; `/coach/create_program` 2 TODO |
| Nutritionniste / Docteur / Admin | working | tel. ; BI par rôle |
| Publications / équipes / annuaire pros | working | code/tel. ; modération absente |
| 3D / anatomie | partial | procédural sans GLB |
| ML vidéo | partial / research | accuracy 36,4 % test clips |
| Abonnement / paiement | demo | `[DEMO]` explicite |
| Planning, SSE, push, SMTP, n8n | missing | — |
| Projections ML 6/12 mois | missing | — |
| Compétitions / rendez-vous | missing | — |
| FastAPI | missing | — |
| Consentements structurés / audit serveur | missing/partial | — |

Détail complet (fichiers, routes, sources, tests, risques) : `FEATURE_STATUS_MATRIX.md`.

---

## 5. Datasets déjà disponibles

| Élément | Contenu | Stockage |
|---|---|---|
| CIQUAL 2025 | 3 484 aliments (composition nutritionnelle) → `nutrition_catalog.json` (+70 plats curatés = 3 554) | `data/raw/ciqual_2025.xlsx` (non suivi), `data/processed/nutrition_catalog.json`, Mongo `foods` |
| Free Exercise DB + wger exerciseinfo | 958 exercices fusionnés (noms FR/EN, muscles, équipement, difficulté, instructions) | `data/processed/exercise_catalog.json`, `assets/data/exercise_catalog.json`, Mongo `exercises` |
| wger vidéos (CC BY-SA 4.0, Goulart) | 120 clips MP4 (≈1,08 Go, 92 exercices, 1 949,58 s) | `data/raw/videos/` (non suivi), `data/processed/video_catalog.json`, Mongo `videos` |
| Anatomie & CV | 15 groupes musculaires ; 2 classes CV (`squat`, `biceps_curl`) ; 120 clips × 24 frames × 72 features | `anatomy_muscles.json`, `cv_exercise_specs.json`, `cv_pose_features.json` |
| ML vidéo | Random Forest entraîné (accuracy 36,4 %, macro-F1 35,4 %, research-only) | `models/exercise_classifier.joblib`, `ml_report.json` |
| MediaPipe Pose Landmarker lite | modèle `.task` 5,78 Mo (extraction de features) | `data/raw/models/` |
| Manquants (non acquis) | USDA FDC, Open Food Facts (bulk), Mendeley V3, MM-Fit, UI-PRMD | voir registre |

**Base MongoDB `sport_energy`** : `exercises` 958, `foods` 3554, `videos` 120, `feature_content` 1039, `users` 10, `publications` 0 (+ collections écrites par le serveur : `sessions`, `meal_logs`, `water_tracking`, `publication_comments`, `password_resets`).

---

## 6. Sources réelles et restrictions

Registre complet : `docs/data/DATA_SOURCE_REGISTER.md`.

| Source | Licence | Décision / restriction |
|---|---|---|
| CIQUAL 2025 | Etalab 2.0 (inscrite au manifeste) | Attribution ANSES obligatoire ; notice exacte du DOI à confirmer avant usage produit |
| Free Exercise DB | Unlicense (contenu) | OK texte/métadonnées ; **images non utilisées** (droits non établis) |
| wger exerciseinfo | CC BY-SA 4.0 (821), 3.0 (132), CC0 (26) | Attribution par entrée + ShareAlike ; entrées sans auteur exclues |
| wger vidéos | CC BY-SA 4.0 (Goulart, confirmé par mainteneur) | Attribution + ShareAlike ; **entraînement non confirmé** ; droits à l'image à évaluer |
| MediaPipe Pose Landmarker | Apache 2.0 (à confirmer) | Checksum/notice à compléter |
| Open Food Facts | ODbL / DBCL / images CC BY-SA 3.0 | API ponctuelle ; pas de dump ; obligations ODbL à évaluer |
| USDA FDC | CC0 / domaine public | Licence OK, non acquis |
| UI-PRMD | PDDL 1.0 | Licence OK, non acquis, faible priorité |
| Mendeley V3 / MM-Fit | CC BY 4.0 (droit d'auteur) | **Bloqués** : droits des personnes filmées non établis |
| QEVD | Licence recherche Qualcomm | **Rejeté** : usage commercial et redistribution interdits |
| RepDB free | Licence propriétaire | Pas de redistribution ; entraînement **rejeté** ; app uniquement avec attribution |

Aucun scraping YouTube/Instagram/TikTok. Aucune valeur nutritionnelle/KPI/ML inventée.

---

## 7. Risques de migration

| Risque | Impact | Mitigation |
|---|---|---|
| bcryptjs ↔ Python bcrypt (compatibilité hash) | Login cassé | Tests croisés hash/verify avant bascule ; migration douce au login |
| Deux émetteurs JWT | Sessions invalidées | Un seul émetteur actif par fenêtre |
| Double écriture SQLite + Mongo | Doublons incohérents | Source de vérité unique, idempotence par `id`, `upsert` |
| Données santé sans ownership | Fuite | Corriger l'IDOR **avant** migration mesures/pain reports |
| Données locales non synchronisées | Perte définitive | Export device avant mise à jour, migration SQLite contrôlée |
| `node_modules` dans Git | Rollback difficile | Commit isolé + `npm ci` |
| ML 36 % présenté comme fiable | Décision produit erronée | Research-only, pas de score décisionnel |
| GLB absent | Spec §5 non satisfaite | Vrai asset licencié + fallback 2D, ne pas simuler |

**Rollback** : snapshot/export daté avant chaque lot, marqueur `migrationBatchId`, retour d'URL via `--dart-define`, aucune suppression aveugle.

---

## 8. Décisions requises du propriétaire

1. **Backend** : construire FastAPI (façade progressive sur MongoDB, conforme spec) ou conserver Express + amender la spec ?
2. **Lot sécurité Phase 1** : autoriser les correctifs P0/P1 (IDOR, node_modules, CORS/rate-limit/helmet, JWT secret, `/media/processed`) avant toute nouvelle fonctionnalité ?
3. **OpenRouter** : ajouter des crédits (LLM + vision photo) ou assumer le mode local déterministe (RAG + CIQUAL + vision manuelle) ?
4. **Données** : ajouter USDA/OFF ? Confirmer notice CIQUAL ? (Recommandation : ne pas acquérir Mendeley/MM-Fit/QEVD en l'état.)
5. **3D** : acquérir/créer un GLB anatomique licencié ou présenter le rendu actuel comme vue 2.5D ?
6. **Comptes démo** : conserver les 10 comptes seedés en démo (désactivables en prod) ou les retirer ?
7. **Git** : commiter ces 7 livrables sur une branche `phase/0-audit` (non fait : aucun commit sans demande explicite) ?

---

## Format de rapport de phase

| Rubrique | Contenu |
|---|---|
| **Objectifs** | Réaliser l'audit complet en lecture seule (Phase 0) : état réel, fonctionnalités, données, sécurité, écart vs cible, registre des sources. |
| **Fichiers créés** | 7 livrables documentaires uniquement : `AUDIT_CURRENT_STATE.md`, `FEATURE_STATUS_MATRIX.md`, `DATA_INVENTORY.md`, `SECURITY_AUDIT.md`, `MIGRATION_GAP_ANALYSIS.md`, `docs/data/DATA_SOURCE_REGISTER.md`, `PHASE_0_SUMMARY.md`. **Aucun autre fichier modifié.** |
| **Décisions** | Aucune décision technique appliquée (lecture seule). 7 décisions soumises au propriétaire (§8). |
| **Sources de données** | Voir §5 et §6 ; aucun téléchargement effectué. |
| **Tests exécutés (sorties brutes)** | `flutter analyze` → « No issues found! (ran in 18.2s) » ; `flutter test` → « 00:09 +136: All tests passed! » ; `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:3000` → « √ Built build\app\outputs\flutter-apk\app-debug.apk » (27.6s) ; `GET /api/health` → `{"ok":true,"dbConnected":true, ...}` avec compteurs collections ; `python scripts/check_secrets.py` → exit 0 (occurrences limitées à `server/node_modules`, expurgées). `npm run smoke` **non rejoué** (écrit dans la base, incompatible lecture seule) — dernier résultat connu 32/32 (2026-12-23). |
| **Fonctionnalités terminées / partielles / bloquées** | Terminées : auth, athlète, catalogues, CV MVP, coach, nutritionniste, docteur, admin, BI. Partielles : reset password, IA (402), 3D, ML, paiement démo. Bloquées/absentes : FastAPI, planning/SSE/push/SMTP, ML progression, compétitions, consentements structurés. Voir §4. |
| **Risques** | Voir §7. |
| **Limites** | Bonnes pratiques vérifiées sur un seul appareil Android ; pas de test de charge ni multi-utilisateurs ; pas d'audit juridique ; `npm audit` / analyse historique Git non faits ; comportement OpenRouter 402 non re-testé en Phase 0. |
| **Rollback** | Sans objet : aucun changement technique effectué en Phase 0. |
| **Approbations requises** | Réponses aux 7 questions §8 + autorisation explicite de démarrer la Phase 1. |
