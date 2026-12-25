# Plan de migration média Sport Energy vers Backblaze B2

- Date : **24/12/2026**
- Statut : **MEDIA MIGRATION: BLOCKED UNTIL RIGHTS VERIFIED**
- Mode : planification documentaire uniquement. **Aucune migration, aucun upload, aucune écriture MongoDB, aucune création de bucket/clé, aucune modification de code n'a été effectué.**
- Décision préalable : **0 média n'est autorisé** pour le pipeline de production cloud (voir `PINTEREST_B2_LOT_1_RIGHTS.md`, `MEDIA_RIGHTS_VERIFICATION_REPORT.md`).

---

## 1. Principes directeurs

1. **Droits d'abord** : aucun téléchargement, transcodage, upload ou diffusion sans preuve documentée et `production_approved=true`.
2. **Additif et non destructif** : ne jamais modifier les collections existantes (`exercises`, `videos`, `feature_content`), le code CV, le fallback Express ni les vidéos locales existantes.
3. **Feature flags** : `MEDIA_STORAGE_ENABLED=false`, `MEDIA_UPLOAD_ENABLED=false` par défaut ; activation progressive après approbation.
4. **Sauvegarde avant toute écriture** MongoDB ou opération irréversible ; procédure de rollback pour chaque étape.
5. **Aucun moyen de paiement** ; plafonds et alertes B2 vérifiés avant le premier upload ; Event Notifications désactivées.
6. **Traçabilité sans secret** : journal d'audit des actions admin/upload, checksums, versions, preuves de droits référencées ; aucun secret/clé/URL signée complète dans les logs.
7. **Aucune migration automatique Pinterest/wger**.

---

## 2. Portes d'approbation (gates)

| Porte | Condition | État actuel | Action possible avant la porte |
|---|---|---|---|
| **G0 — Droits** | Au moins un média `authorized_for_reuse` + preuve valide + `production_approved=true` (ou décision juridique documentée pour wger) | **BLOQUÉ** : 0 média autorisé | Campagne de demande d'autorisation, classification des Pins ; aucun upload |
| **G1 — Cloud & coûts** | Approbation explicite des plafonds, du bucket privé `sport-energy-media`, des clés restreintes et du budget 0 $ | **EN ATTENTE** | Préparer la configuration, sans créer ni modifier |
| **G2 — Backend** | Code média ajouté, tests unitaires/intégration mockés passés, aucun secret, upload désactivé par défaut | **NON DÉMARRÉ** | Préparer les tests/spécifications |
| **G3 — Flutter** | Service playback/cache et extensions additives prêts, tests existants (130+) non régressés, lecteur par défaut inchangé | **NON DÉMARRÉ** | Tests unitaires sur le futur code |
| **G4 — Mise en service contrôlée** | Un média autorisé de test ou premier lot approuvé, sauvegarde MongoDB, monitoring actif | **BLOQUÉ** | Valider procédure et plan de rollback |

---

## 3. Étapes de migration (à exécuter uniquement après approbation)

### Étape 0 — Vérification des droits (préalable bloquant)

- Utiliser l'inventaire existant des **406 Pins** (`PINTEREST_MIGRATION_INVENTORY.json`) sans recollecter Pinterest.
- Conserver `metadata_only` pour tous les Pins non autorisés.
- Pour les **279** candidats vidéo `permission_required` et les **127** `pending_verification`, mener le workflow de demande de droits (voir architecture §10) : titulaire, portée des six permissions (view/download/store/host/redistribute/commercial), preuve, date, expiration.
- Pour les **120 clips wger** locaux : documenter la décision juridique sur les droits à l'image et les obligations ShareAlike des dérivés avant toute éligibilité cloud.
- Mettre à jour les statuts uniquement avec preuves archivées. **Aucun téléchargement pendant cette étape.**

### Étape 1 — Préparation cloud (après approbation G1)

1. Vérifier à nouveau l'absence de moyen de paiement et l'état B2.
2. Configurer les plafonds/alertes selon `BACKBLAZE_CAPS_CONFIGURATION_PROPOSAL.md` ; attendre la propagation (≤ 10 min) ; vérifier l'absence de `No Cap` sur catégories protégées.
3. Créer le bucket privé `sport-energy-media` (`allPrivate`), Event Notifications désactivées, sans accès public.
4. Créer les clés restreintes : lecture runtime (`media/`, `readFiles` min.) et écriture admin (`media/exercises/`, `writeFiles`+`readFiles` min.), séparées ; ne jamais utiliser la Master key.
5. Stocker les secrets dans `server/.env` non versionné ; vérifier `.gitignore` et absence de secret dans Git/logs.
6. Vérifier les plafonds et l'état du compte avant tout objet.

### Étape 2 — Fondations backend (G2)

1. Ajouter les variables `MEDIA_*` dans `backend/app/config.py` (valeurs par défaut désactivées/vides).
2. Ajouter `boto3` dans `backend/requirements.txt` au moment de l'implémentation (pas dans ce lot).
3. Créer l'interface `MediaStorage` et l'implémentation B2S3 (`media_storage.py`) : lecture/écriture, head, suppression séparée ; aucune journalisation de secret/URL signée.
4. Créer le service `media_catalog_service.py` : lecture `exercise_media`, gate de droits, sélection de variante, budgets/quotas, calcul des métadonnées publiques.
5. Créer le routeur `backend/app/routers/media.py` avec les endpoints de `SPORT_ENERGY_FASTAPI_MEDIA_API_SPEC.md`, dont la passerelle Range opaque ; l'enregistrer dans `main.py` avec `prefix="/api"` (modification minimale).
6. Implémenter la journalisation d'audit sans secret et la redaction.
7. Tests backend **sans réseau réel** (boto3 mocké) : auth, droits, TTL, Range, erreurs, quotas, absence de secrets.

### Étape 3 — Fondations Flutter (G3)

1. Créer `MediaPlaybackInfo`, `MediaPlaybackService`, `MediaCacheService`, proxy local optionnel.
2. Étendre additivement `ConnectivityService` (Wi-Fi/mobile) et `VideoPlayerWidget` (params optionnels cache/local/refresh) sans casser le comportement `videoUrl`.
3. Brancher les pages exercice seulement si un média cloud approuvé existe ; conserver le fallback vidéo locale actuel.
4. Tests unitaires/widgets : LRU 500/80/70, versions, intégrité, reprise, refresh unique, non-régression des 130+ tests existants.

### Étape 4 — Préparation MongoDB (G4, après sauvegarde)

1. **Sauvegarde complète** de la base `sport_energy` (dump vérifié) avant toute écriture.
2. Créer la collection `exercise_media` et les index proposés (`media_id` unique, `exercise_id+asset_id+version` unique, index de requête).
3. Écrire un script de validation en **`--dry-run`** qui lit l'inventaire/JSON sans écrire ; vérifier le schéma et les droits.
4. Aucune écriture de masse ; aucune modification des collections existantes.
5. Prévoir un script de rollback (suppression des documents créés par la migration, restauration de la sauvegarde si nécessaire).

### Étape 5 — Ingestion d'un média autorisé (unitaire, contrôlée)

Prérequis : preuve de droits archivée, `rights_status` cible `authorized_for_reuse`, validation admin.

1. **Contrôle du fichier source** : provenance autorisée, droits, pas de DRM contourné, type MIME réel, `ffprobe` (durée, résolution, codec), taille, SHA-256.
2. **Préparation** : MP4 H.264/AAC `faststart` ; variantes 480p/720p si transcodage validé ; vignette WebP ; nommage strict ; pas de métadonnées PII inutiles.
3. **Checksum** : calcul SHA-256 de chaque variante et vignette.
4. **Upload contrôlé** : via outil admin avec clé écriture restreinte, préfixe `media/exercises/{exercise_id}/{asset_id}/v{version}/` ; aucun écrasement (nouvelle version).
5. **Vérification post-upload** : `HeadObject` (taille, content-type, checksum si disponible), téléchargement de contrôle ou comparaison ; vérifier absence d'accès public.
6. **Écriture métadonnée** : document `exercise_media` avec `rights_evidence`, `production_approved=true` uniquement après toutes les vérifications ; journal d'audit.
7. **Test de lecture** : `/playback` + `/stream` Range + `/thumbnail` ; vérifier le gate (un média non approuvé doit être refusé).
8. **Rollback unitaire** : désactiver `production_approved`, supprimer/révoquer la métadonnée, supprimer l'objet selon procédure approuvée, invalider le manifeste.

### Étape 6 — Bascule progressive (feature flag)

- Activer le mode cloud **par exercice ou par lot** uniquement pour les médias approuvés et testés.
- Les autres exercices conservent la vidéo locale/fallback existante.
- Surveiller : erreurs 401/403/404/416/429/503, temps de démarrage, rebuffering, egress/stockage B2, quotas, cache hit.
- Critères d'arrêt/rollback : taux d'erreur anormal, plafond atteint, secret détecté, corruption, régression significative → repasser le feature flag à local, investiguer sans ajouter de carte.

### Étape 7 — Supervision et exploitation

- Vérifier mensuellement : stockage, egress, transactions Class B, absence de Class D, absence de moyen de paiement, alertes 75 %/100 %.
- Auditer les accès admin/upload, les droits expirés et les versions obsolètes.
- Nettoyer les anciennes versions uniquement après expiration du cache/TTL et validation ; conserver les preuves de droits.
- Retirer un média immédiatement en cas de retrait de droits : désactiver `production_approved`/`rights_status`, invalider manifeste et cache, supprimer objet selon procédure approuvée.

---

## 4. Fichiers futurs (liste prévisionnelle, aucun modifié dans ce lot)

### Backend

| Fichier | Action | Note |
|---|---|---|
| `backend/app/config.py` | Modifier | Ajouter champs `MEDIA_*` sûrs par défaut |
| `backend/requirements.txt` | Modifier | Ajouter `boto3` à l'implémentation uniquement |
| `backend/app/services/media_storage.py` | Créer | Interface + B2S3 (clés séparées lecture/écriture) |
| `backend/app/services/media_catalog_service.py` | Créer | Gate droits, variantes, quotas, métadonnées publiques |
| `backend/app/routers/media.py` | Créer | Endpoints spécifiés + passerelle Range |
| `backend/app/main.py` | Modifier minimalement | Inclure le routeur média `/api` |
| `backend/tests/test_media_api.py` | Créer | Tests mockés auth/droits/TTL/Range/erreurs |
| `backend/tests/test_media_storage.py` | Créer | Tests clés/TTL/validation, sans secrets |
| `backend/app/ratelimit.py` | Réutiliser | Limitation des routes média |

**À ne pas toucher :** `backend/app/routers/catalog.py`, `backend/app/routers/athlete_cv.py`, `backend/app/cv/*`, `backend/app/athlete/*`, collections MongoDB existantes, `server/src/*`.

### Flutter

| Fichier | Action |
|---|---|
| `lib/models/media_playback_info.dart` | Créer |
| `lib/services/media_playback_service.dart` | Créer |
| `lib/services/media_cache_service.dart` | Créer |
| `lib/services/local_media_cache_server.dart` | Créer (optionnel, feature flag) |
| `lib/services/connectivity_service.dart` | Modifier additivement |
| `lib/widgets/common/video_player_widget.dart` | Modifier additivement |
| Pages exercice | Brancher le mode cloud avec fallback local |
| `test/services/*media*` | Créer tests LRU/version/intégrité/refresh |
| Tests widgets | Étendre sans régression |

### Outils / data

| Élément | Action |
|---|---|
| Script admin d'ingestion (hors app) | Créer après approbation : validation droits, transcodage, checksum, upload, vérification |
| Script `--dry-run` de validation `exercise_media` | Créer avant toute écriture MongoDB |
| Sauvegarde MongoDB préalable | Obligatoire avant écriture |
| `docs/cloud-media/*` | Mettre à jour les statuts/preuves au fil de l'eau, sans secret |

---

## 5. Plan de rollback

| Étape | Rollback |
|---|---|
| Plafonds/bucket/clés | Révoquer les clés créées, supprimer les objets de test autorisés, supprimer le bucket vide, restaurer plafonds précédents si nécessaire (sans toucher à la facturation/carte) |
| Backend | Désactiver `MEDIA_STORAGE_ENABLED`/`MEDIA_UPLOAD_ENABLED`, retirer le routeur derrière flag, revenir au commit précédent |
| Flutter | Désactiver le feature flag cloud, revenir au lecteur `videoUrl`/fallback local ; le cache local peut être purgé |
| MongoDB | Supprimer les documents créés dans `exercise_media` (jamais les collections existantes) ; restaurer la sauvegarde si nécessaire |
| Média | Retirer `production_approved`, désactiver/invalider les droits, supprimer l'objet B2 via procédure approuvée, invalider le manifeste/cache |
| Incident sécurité | Révoquer immédiatement les clés restreintes, purger les caches/logs sensibles, rotation, enquête sans exposer de secret |

---

## 6. Critères d'acceptation de la migration (après droits)

- Au moins un média possède une preuve de droits valide couvrant hébergement, diffusion et réutilisation, avec `rights_status=authorized_for_reuse` et `production_approved=true`.
- Aucune ressource créée avant l'approbation G1.
- Bucket privé, clés restreintes séparées, plafonds vérifiés, Event Notifications désactivées.
- Backend et Flutter : tests existants + nouveaux passent ; `flutter analyze` 0 problème ; aucune régression CV/lecture locale/Express.
- Aucun secret dans le code, les logs, les réponses, l'APK ou la base.
- Test terrain Infinix HOT 20 validé (lecture, reprise, cache, réseau, hors-ligne).
- Rollback testé sur un média de test autorisé.
- Monitoring et alertes actifs ; absence de moyen de paiement maintenue.

---

## 7. Conclusion

**MEDIA MIGRATION: BLOCKED UNTIL RIGHTS VERIFIED**
**LOT 3: DESIGN COMPLETE / IMPLEMENTATION NOT STARTED**

Le plan est prêt, mais aucune étape d'ingestion ne peut commencer : **0 média autorisé**. La prochaine action autorisée est la campagne de vérification des droits / décision juridique, puis l'approbation explicite pour les plafonds, le bucket, les clés et le code.
