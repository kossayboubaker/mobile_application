# Rapport LOT 5 — Validation finale Phase 2 (Express → FastAPI)

**Branche** : `phase/2-fastapi-migration`
**Statut** : validation technique terminée — **aucune bascule production effectuée**, décision propriétaire requise
**Date** : 2026-12-24

## 1. Synthèse

| Point de contrôle | Résultat |
|---|---|
| FastAPI assure les parcours migrés (modules 1–9) avec parité fonctionnelle | ✅ 35/35 pytest, 13/13 endpoints publics identiques, 21/21 tests de parité live |
| Parité sécuritaire (auth, rôles, propriété, jetons, limiteurs) | ✅ Tests dédiés verts + interopérabilité jetons Express ↔ FastAPI |
| Aucune régression Express | ✅ smoke 33/33, security 37/37, refresh 30/30 |
| Flutter | ✅ `flutter analyze` 0 problème, `flutter test` 136/136 |
| Build APK | ✅ APK debug construit et installé (cible `:8000` pour le test de bascule, puis restauré sur `:3000`) |
| Appareil réel Infinix HOT 20 | ✅ Login → Dashboard → Profil (données réelles DB) → Bibliothèque → redémarrage (session conservée) → Déconnexion, tout servi par FastAPI |
| Proxy de secours | ✅ `/api/publications` via FastAPI `:8000` = réponse Express `:3000` |
| Données | ✅ aucune perte, aucun changement de schéma, aucun script de migration exécuté |

## 2. Tests exécutés (preuves)

### Backend

| Suite | Commande | Résultat |
|---|---|---|
| pytest (unitaire + intégration Atlas + parité live) | `python -m pytest backend/tests -q` | **35 passed**, 1 warning tiers |
| Parité live détaillée | `python -m pytest backend/tests/test_cross_server_parity.py backend/tests/test_health_parity.py -v` | **21 passed** |
| Script de parité | `python backend/scripts/parity_check.py` | `PARITY OK - collections {"exercises": 958, "foods": 3554, "videos": 120, "publications": 0, "users": 10, "featureContent": 1039} - 13 endpoints publics identiques` |
| Express smoke | `npm run smoke` | **33/33 passed** |
| Express sécurité | `npm run security:test` | **37 passed, 0 failed** |
| Express refresh | `npm run refresh:test` | **30 passed, 0 failed** |

### Flutter

| Étape | Résultat |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | **136 tests passed** |
| `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:8000` | APK construit (24 s), installé sur Infinix HOT 20 |
| `flutter build apk --release ...` | Échec d'un bug de lint Android dans le plugin tiers `camera_android_camerax` (`NoSuchMethodError: List.removeLast()` dans `CommentDetector`, JDK/lint de l'environnement). Non lié à notre code ; les lots précédents validaient aussi en APK debug. À traiter séparément (mise à jour AGP/lint ou désactivation de la tâche lint release). |
| APK final réinstallé | Reconstruit avec `MONGO_API_URL=http://192.168.1.116:3000` (Express) pour laisser l'appareil dans son état de développement habituel |

### Test réel sur Infinix HOT 20 (`09725372AV003261`) — client pointé sur FastAPI `:8000`

1. Données app effacées → lancement → écran de connexion.
2. Connexion `test.phone@sportenergy.tn` → FastAPI log : `POST /api/auth/login 200`.
3. Dashboard affiché (`Bonjour, Phone`) avec `feature-content` servis par FastAPI (`home_categories`, `campaigns`).
4. Onglet Profil : `Test Phone`, `Athlète • Membre depuis 2026` (données réelles DB) — `GET /api/auth/me 200`.
5. Bibliothèque : catégories via `feature-content?feature=exercise_catalog` (FastAPI) + exercices du catalogue local.
6. `am force-stop` puis relance → Dashboard restauré directement (jeton sécurisé relu, `GET /api/auth/me 200`).
7. Déconnexion depuis Profil → `POST /api/auth/logout 200`, retour à l'écran de connexion.
8. Proxy : `GET :8000/api/publications?limit=1` renvoie la même réponse que `GET :3000/api/publications?limit=1`.

Logs FastAPI confirment que toutes les requêtes de l'appareil (`192.168.1.178`) ont été servies par FastAPI.

## 3. Plan de bascule (à valider par le propriétaire — non exécuté en production)

### Prérequis

1. Confirmer que la version `main`/branche de livraison contient les lots 1–4.
2. Sauvegarde MongoDB Atlas vérifiée (`npm run backup` + script de vérification du Lot 1).
3. Serveur FastAPI lancé avec les variables de `server/.env` **plus** `EXPRESS_FALLBACK_URL=http://127.0.0.1:3000` (ou URL interne Express) :
   ```bash
   EXPRESS_FALLBACK_URL=http://127.0.0.1:3000 \
     python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --app-dir backend
   ```
4. Express reste lancé sur `:3000` (API de secours + routes non migrées : IA, social, nutrition, etc.).
5. Reconstruire l'APK avec `--dart-define=MONGO_API_URL=http://<IP_SERVEUR>:8000`.

### Pendant la bascule (canari)

1. `/api/health` et `/api/v1/health` → 200, `dbConnected: true`.
2. Menus : connexion, dashboard, bibliothèque, profil, séances, repas, hydratation, coach/nutritionniste (annuaire).
3. Fonctions non migrées (IA, publications, défis/équipes) via proxy → vérifier qu'elles répondent comme avant.
4. Surveiller les logs FastAPI (aucun jeton, aucune erreur 5xx) et les `429` anormaux.
5. Comparer les compteurs `collections` avant/après (aucune perte).

### Critères de succès

- Parcours migrés fonctionnels sur appareil réel, aucune erreur 5xx, aucune régression Flutter.
- Tests `pytest`, `smoke`, `security:test`, `refresh:test`, `flutter test` au vert sur la configuration de bascule.

### Rollback (immédiat, sans perte de données)

1. Reconstruire/réinstaller l'APK avec `MONGO_API_URL=http://<IP_SERVEUR>:3000` (Express), ou restaurer le build précédent.
2. Arrêter FastAPI ; Express étant intact et seul écrivain de la base, aucune reprise de données n'est nécessaire.
3. Les sessions créées par FastAPI sont dans `refresh_sessions` au format identique : elles restent lisibles par Express (rollback sans déconnexion forcée). En cas de doute, `POST /api/auth/logout-all` ou purge des sessions de test.
4. Les hooks/outils éventuels pointant sur `:8000` repassent sur `:3000`.

### Après validation prolongée (optionnel, plus tard)

- Retirer Express uniquement après accord explicite et lorsque les routes IA/social/autres seront migrées ou remplacées. Aucune suppression n'est faite dans cette phase.

## 4. Risques résiduels

| Risque | Niveau | Commentaire |
|---|---|---|
| Limiteurs en mémoire par processus | Faible en mono-instance | À partager si déploiement multi-workers |
| Routes IA / social / nutrition non migrées | Faible | Couvertes par le proxy Express tant qu'il est configuré |
| Build release bloqué par lint du plugin caméra | Moyen (build) | Bug d'outillage tiers, sans impact sur le code ; APK debug validé |
| Dette de double implémentation Express/FastAPI | Moyen (transition) | Express gelé comme référence, retrait seulement après accord |

## 5. Fichiers créés / modifiés (Lot 5)

- `docs/phase-2/LOT_5_REPORT.md` (ce rapport, créé).
- Aucun code applicatif modifié dans ce lot : uniquement des vérifications, builds APK et tests appareil réel.

## 6. Conclusion Phase 2

Les lots 1 à 4 sont livrés et validés ; le lot 5 conclut la validation technique avec succès.
**FastAPI assure les parcours migrés en parité fonctionnelle et sécuritaire vérifiée**, Express reste en
secours, et le plan de bascule/rollback ci-dessus est prêt. La Phase 2 est considérée terminée côté
technique ; **la bascule en production attend la validation explicite du propriétaire**.
