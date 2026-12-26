# Test Report — Sport Energy

> Résultats **réels et mesurés** au commit courant de la branche `version_cloud`.
> Aucun résultat n'est simulé ni extrapolé. Les tests non exécutables dans
> l'environnement courant sont signalés explicitement.

---

## 1. Environnement d'exécution

| Outil | Disponibilité | Version |
| --- | --- | --- |
| Python | ✅ | 3.12.16 (venv dédié `/workspace/.venv`) |
| pytest | ✅ | via `backend/requirements-dev.txt` |
| mongomock | ✅ | mode `SPORT_ENERGY_TEST_MODE=mock` |
| Node.js | ✅ | v24.1.0 |
| Flutter / Dart | ❌ **absent** | non exécutable ici |
| adb (appareil Android) | ❌ **absent** | non exécutable ici |
| MongoDB Atlas live | ❌ non configuré | `MONGODB_URI` absent |

---

## 2. Backend FastAPI — tests hors-ligne

### Commande
```bash
SPORT_ENERGY_TEST_MODE=mock python -m pytest backend/tests -q
```

### Résultat mesuré
```
111 passed, 22 skipped, 5 warnings in 11.74s
```

| Indicateur | Valeur |
| --- | --- |
| Tests réussis | **111** |
| Tests ignorés | **22** |
| Tests échoués | **0** |

### Couverture fonctionnelle (fichiers de test)

Auth, utilisateurs, catalogue, données santé, profil/mesures/objectifs/
classification/programme/analytique athlète, CV, médias, IA (calories, ask,
**meal-analysis**), nutrition, **publications (flux social)**, quotas IA,
santé (`/api/health`), index, parité inter-serveurs.

### Détail des 22 tests ignorés (raisons réelles)

| Fichier | Nombre | Raison |
| --- | --- | --- |
| `test_cross_server_parity.py` | 15 | Serveurs live (FastAPI **et** Express) indisponibles — `Connection refused` |
| `test_health_parity.py` | 6 | Services live indisponibles pour le test de parité |
| `test_cv_api.py` | 1 | `cv2` (OpenCV) non installé dans l'environnement |

Ces tests nécessitent soit des services en cours d'exécution, soit une
dépendance binaire optionnelle. Ce ne sont pas des échecs.

---

## 3. Sécurité — scan des secrets

### Commande
```bash
python scripts/check_secrets.py
```

### Résultat mesuré
```
Secret scan passed.
```

Aucun secret détecté dans le dépôt. CI associée :
`.github/workflows/secret-scan.yml`.

---

## 4. Tests Express — NON exécutés

Les scripts `server/src/smoke_test.js` et `server/src/security_test.js` sont des
tests **d'intégration** : ils appellent un serveur HTTP (`http://127.0.0.1:<PORT>`)
en cours d'exécution, adossé à MongoDB. Sans base live et sans serveur démarré,
leur exécution produirait des échecs de connexion qui ne traduiraient **aucun
défaut de code**.

Pour les exécuter (environnement avec base) :
```bash
cd server && npm ci && npm run seed && npm start &
npm run smoke && npm run security:test
```

---

## 5. Flutter — `flutter analyze` / `flutter test` — NON exécutés

Le SDK Flutter/Dart est **absent** de cet environnement d'exécution
(`flutter` et `dart` introuvables). Les commandes n'ont donc **pas** été lancées
et aucun résultat n'est revendiqué pour cette session.

Dernière mesure connue (session antérieure, hors ce sandbox) : **216 tests
Flutter verts** et `flutter analyze` sans erreur. À **re-vérifier sur un poste
disposant du SDK** avant livraison :
```bash
flutter analyze && flutter test
```

---

## 6. Tests sur téléphone Android physique — NON exécutés

Aucun appareil n'est connecté à cet environnement (pas d'`adb`). Voir
`docs/ANDROID_DEVICE_TESTING.md` et `docs/REGLE_DEV_TEST_TELEPHONE_PHYSIQUE.md`
pour la procédure côté poste local.

---

## 7. Intégration live (MongoDB / B2 / Pinterest / IA)

| Intégration | Test live | Raison |
| --- | --- | --- |
| MongoDB Atlas | non exécuté | `MONGODB_URI` non fourni → `/api/health` renvoie `503` (attendu) |
| Backblaze B2 | non exécuté | identifiants non fournis (stockage désactivé) |
| Pinterest | non exécuté | identifiants non fournis (import `dry_run`) |
| Fournisseur IA | non exécuté | clé/crédits non fournis (repli déterministe actif) |

Ces intégrations disposent de tests **hors-ligne avec mocks** (contrats
verrouillés) ; les tests live sont **ignorés** proprement tant que les accès ne
sont pas fournis (voir §2).

---

## 8. Synthèse

| Suite | Statut | Preuve |
| --- | --- | --- |
| Backend FastAPI (mock) | ✅ | `111 passed, 22 skipped, 0 failed` |
| Scan secrets | ✅ | `Secret scan passed.` |
| Express (smoke/security) | ⚠️ non exécuté | nécessite base + serveur live |
| Flutter (analyze/test) | ⚠️ non exécuté | SDK absent du sandbox |
| Android physique | ⚠️ non exécuté | appareil non connecté |
| Intégrations live | ⚠️ non exécuté | accès externes non fournis |
