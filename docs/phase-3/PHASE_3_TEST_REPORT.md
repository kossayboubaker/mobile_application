# PHASE 3 — Rapport de tests et validation (Étape 8)

**Branche** : `phase/3-smart-athlete-profile`
**Date** : 2026-12-24
**Objet** : validation technique complète de la Phase 3 (backend FastAPI + MongoDB, Flutter,
non-régression Express, appareil réel Infinix HOT 20).

## 1. Synthèse des résultats

| Suite / contrôle | Résultat |
|---|---|
| `python -m pytest backend/tests -q` | **52 passed**, 1 warning tiers (`python_multipart`), 83,86 s |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **149 tests passed** |
| APK debug (`--dart-define=MONGO_API_URL=http://192.168.1.116:8000`) | ✅ Construit, installé sur Infinix HOT 20 (`09725372AV003261`) |
| Vérification réelle sur appareil | ✅ Dashboard 360°, filtres, objectifs, mesures, profil, persistance de session, redémarrage |
| Express `npm run smoke` | **33/33 passed** |
| Express `npm run security:test` | **37 passed, 0 failed** |
| Express `npm run refresh:test` | **30 passed, 0 failed** |
| Parité FastAPI / Express | Inchangée (aucune route existante modifiée) |
| Perte de données | Aucune |
| Secrets dans Git / rapports | Aucun |

## 2. Tests backend (pytest)

Commande exécutée le 2026-12-24, serveurs locaux Express (:3000) et FastAPI (:8000) actifs,
Atlas accessible :

```
python -m pytest backend/tests -q
52 passed, 1 warning in 83.86s
```

### 2.1 Répartition

| Fichier | Tests | Rôle |
|---|---|---|
| `test_athlete_profile_api.py` | 4 | Étape 1 — auth obligatoire + modèle vide, validation bornes/dates, upsert + champs calculés (âge, IMC, complétude) + PATCH, ownership + RBAC (Admin/Coach/partage) |
| `test_athlete_measurements_api.py` | 4 | Étape 2 — auth/validation/unités/estimation, lot multi-mesures + IMC + synchronisation profil, historique/séries/pagination/ownership, interprétation IMC adulte vs mineur |
| `test_athlete_goals_api.py` | 4 | Étape 3 — auth/validation/7 types, évaluation réaliste + avertissements, cycle progression → `achieved` + PATCH + annulation, ownership/pagination/expirés |
| `test_athlete_classification_api.py` | 3 | Étape 4 — activité manuelle/summary/ownership, débutant vs professionnel + historique, évolution déterministe avec l'activité |
| `test_ai_interfaces.py` | 2 | Étape 7 — capacités authentifiées + tous services `not_integrated`, refus explicite de simuler (`run()` lève) |
| **Sous-total Phase 3** | **17** | |
| `test_auth_api.py`, `test_catalog_api.py`, `test_health_data_api.py`, `test_cross_server_parity.py`, `test_health_parity.py` | 35 | Non-régression FastAPI (auth, catalogue, santé, parité live Express) |

### 2.2 Ce que couvrent les tests Phase 3

- **Sécurité** : `401` sans jeton sur chaque famille d'endpoints ; `403`/`404` sur les données
  d'un autre utilisateur ; accès Admin au profil ; accès Coach uniquement si `shareWithCoach: true` ;
  impossibilité de lire mesures/objectifs d'autrui ; impossibilité de passer `userId` dans le corps.
- **Validation** : bornes de profils et mesures, dates futures refusées, types/unités/plages
  invalides, direction des objectifs de poids, résolution `NaN`/`Infinity`.
- **Calculs déterministes** : âge révolu, IMC et interprétation adaptée à l'âge, progression
  d'objectif (y compris inversion de cible), passage automatique à `achieved`, classification
  (dimensions, score, niveau, plancher déclaré, `programTier`/`volumeGuidance` distincts).
- **Historique** : pagination `limit`/`offset`, filtres `type`/`from`/`to`/`status`/`range`,
  conservation de l'historique d'évaluations, séries chronologiques, dates d'expiration.
- **Estimation vs mesure** : `camera_estimate` marqué `isEstimated` + `pending`, refus de
  validation forcée, IMC toujours estimé.
- **IA** : `GET /athlete/ai/capabilities` authentifié, `status: "not_integrated"`,
  `integrated: false`, `model: null`, aucun résultat simulé.

## 3. Tests Flutter

### 3.1 Analyse statique
```
flutter analyze
No issues found! (ran in 3.8s)
```

### 3.2 Tests unitaires et widgets
```
flutter test
00:11 +149: All tests passed!
```

Nouveaux tests Phase 3 :
- `test/models/athlete_profile_models_test.dart` (8 tests) : parsing/validation des modèles
  profil, mesures, objectifs, classification ; valeurs par défaut ; champs calculés.
- `test/widgets/athlete_phase3_pages_test.dart` (4 tests) : rendu des pages Phase 3 sans
  exception (profil sportif intelligent, ajout de mesure, objectifs, dashboard 360°).
- `test/widgets/bi_charts_test.dart` (3 tests, étendu) : rendu des graphiques BI de base
  (dont Line/Bar/Pie/Radar/Area) — compatibilité avec les nouveaux paramètres d'axe.

Les tests existants (services, thème, providers, base locale, auth, IA proxy, caméra, etc.)
restent tous verts : aucune régression (136 tests avant Phase 3, 149 après).

## 4. Non-régression Express (serveur de référence)

| Commande | Résultat |
|---|---|
| `npm run smoke` | **33/33 passed** |
| `npm run security:test` | **37 passed, 0 failed** |
| `npm run refresh:test` | **30 passed, 0 failed** |

Le serveur Express n'a pas été modifié pendant la Phase 3 ; la parité FastAPI existante
(auth, catalogue, santé, proxy) reste intacte (tests de parité pytest verts). **Aucune bascule
production n'a été effectuée.**

## 5. Validation sur appareil réel (Infinix HOT 20)

APK debug construit avec `--dart-define=MONGO_API_URL=http://192.168.1.116:8000` et installé via
ADB (`09725372AV003261`). Client pointé sur FastAPI `:8000` pour exercer les endpoints Phase 3.

### Parcours vérifié
1. Connexion compte athlète de test (session conservée après redémarrage : « Bonjour, Phone »).
2. Profil → « Dashboard Athlète 360° » : chargement sans erreur ; profil physique, niveau,
   objectifs, graphiques, calendrier, régularité et statistiques s'affichent avec des **données
   réelles** issues de l'API.
3. Défilement jusqu'en bas : Calendrier d'activité, Indicateurs de régularité, Statistiques
   mensuelles, Objectifs, Historique des mesures — lisibles sur écran 360 dp.
4. Filtres de période : sélection « 3 mois » appliquée correctement (rechargement des séries).
5. Bouton actualiser (AppBar) : rechargement complet sans exception.
6. Page Objectifs : cartes objectifs sans débordement ; actions (progression/annulation) disponibles.
7. Profil : liens rapides vers les écrans Phase 3 (profil sportif, mesures, objectifs, dashboard)
   sans exception de rendu.
8. Mesures : saisie/enregistrement et remontée dans le dashboard (poids, historique).
9. Arrêt forcé + relance : session restaurée, données Phase 3 persistées en base.

### Défauts détectés lors de la validation et corrigés

Tous corrigés dans le commit `a4ef52d` (branche `phase/3-smart-athlete-profile`), puis
revalidés sur appareil (`flutter analyze` 0 problème, `flutter test` 149 passed) :

| Défaut | Cause | Correction |
|---|---|---|
| Crash du dashboard (`RenderLineChart ... infinite size`, `Infinity or NaN toInt`, cascade d'assertions `_InactiveElements`) | Cartes `BiChartCard` sans hauteur bornée pour `BiAreaTrendChart`/`BiBarComparisonChart` dans une `ListView` | Hauteur ajoutée aux 3 cartes (`200`, `195`, `190`) |
| Axe Y mensuel affichant des valeurs négatives (-2..2) sans données | `minY` non borné à 0 | `minY` ramené à 0 si toutes les valeurs sont ≥ 0 |
| Étiquettes d'axe dupliquées / pas incohérents (76,76 / 1,1,1 / pas 0,5) | `SideTitles` sans `interval` et arrondis | `_niceAxisInterval` + `interval` + filtrage des non-multiples ; `integerAxis` pour les séances |
| Carte « Régularité » illisible sur 360 dp (libellés coupés lettre par lettre) | Jauge côte à côte avec les lignes | Jauge empilée au-dessus (taille 120), libellés `maxLines: 1` + ellipse |
| Exception ListTile dans `SportEnergyCard` (liens rapides du profil) | ListTile dans un `DecoratedBox` | Enveloppe `Material(color: Colors.transparent)` |
| Débordement de la carte objectif (47 px sur 360 dp) | Deux boutons dans une `Row` | `Wrap(alignment: WrapAlignment.end)` |
| Endpoints Flutter `/api/athlete/...` en double préfixe `/api/api/...` | `MongoApiService.uri()` ajoute déjà `/api` | Chemins corrigés en `/athlete/...` (20 méthodes, `auth: true`) |

## 6. Limites de validation et points à traiter

- **Build APK release** : toujours bloqué par le bug de lint du plugin tiers
  `camera_android_camerax` (`NoSuchMethodError: List.removeLast()`), déjà présent en Phase 2 ;
  indépendant du code Phase 3. Validation effectuée en APK debug (comme en Phase 2).
- **Tests live multi-appareils** : un seul appareil physique a été utilisé (Infinix HOT 20,
  écran 360 dp).
- **Performance** : pagination et plage de séries plafonnées côté serveur ; tests sur des volumes
  de données modestes (compte de test).
- **Index MongoDB** : non encore provisionnés (l'application n'en crée aucun automatiquement) ;
  voir `PHASE_3_MONGODB_SCHEMA.md` § 7.
- **IA** : volontairement non testée sur des réponses réelles (aucun modèle intégré) — seuls
  le statut `not_integrated` et le refus de simuler sont testés.

## 7. Sécurité et données

- Aucun secret (mot de passe, jeton, URI MongoDB, clé) n'apparaît dans ce rapport ni dans les
  journaux de test.
- Les tests utilisent des comptes de test dédiés et créés/nettoyés par les fixtures ; aucune
  donnée de production n'a été modifiée.
- Toutes les routes Phase 3 sont couvertes par des tests d'authentification et d'ownership.
- Aucun script de migration n'a été exécuté ; aucune collection existante n'a été modifiée.

## 8. Conclusion

L'Étape 8 est validée : le périmètre Phase 3 (backend, Flutter, non-régression Express, appareil
réel) passe l'ensemble des contrôles, et les défauts d'exécution détectés sur appareil ont été
corrigés et revalidés. La documentation finale (Étape 9) accompagne cette validation.
