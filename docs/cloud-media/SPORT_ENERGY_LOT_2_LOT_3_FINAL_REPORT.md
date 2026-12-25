# Rapport final — Backblaze B2 Security & Media Integration Preparation (LOT 2 + LOT 3)

- Date : **24/12/2026**
- Rôle : Senior Cloud Architect / Backend Engineer / Flutter Architect / DevOps Engineer / Security Specialist
- Périmètre : audit de sécurité en lecture seule, propositions de plafonds et de clés, architecture cloud média, spécification API FastAPI, conception du cache Flutter, plan de migration, plan de test.
- Mode : **documentation uniquement**. Aucun code, aucune base, aucun bucket, aucune clé, aucun média, aucune configuration de facturation ou de plafond n'a été modifié.

---

## 1. Statuts finaux

**LOT 2: AUDIT COMPLETE / APPROVAL REQUIRED**

**LOT 3: DESIGN COMPLETE / IMPLEMENTATION NOT STARTED**

**MEDIA MIGRATION: BLOCKED UNTIL RIGHTS VERIFIED**

---

## 2. État du compte Backblaze B2 (revérifié le 24/12/2026, lecture seule)

| Élément | État observé |
|---|---|
| Compte B2 | Actif, e-mail vérifié, 2FA activée |
| Moyen de paiement | **Aucun** ; aucun abonnement payant |
| Bucket | **0 bucket** créé |
| Clés restreintes | **0 clé restreinte** créée |
| Master Application Key | Présente (capacités complètes, expiration `Never`) ; **secret non lu, non reproduit** ; ne doit jamais être utilisée par l'application |
| Stockage | 0 Go / 0 octet |
| Bande passante téléchargée | 0 octet |
| Transactions Class C | 3 observées en décembre (contre 1 au rapport d'activation — écart documenté) |
| Plafonds | Valeurs par défaut, non modifiés |
| Event Notifications (Class D) | Non activées → Class D attendue à 0 |
| Alertes | E-mail configuré, seuils 75 % / 100 % |

### Plafonds actuellement affichés (inchangés)

| Ressource | Aujourd'hui | Limite affichée |
|---|---:|---:|
| Stockage | `$0.00 (0 bytes)` | `$0.00 (10 Go)` |
| Bande passante de téléchargement | `$0.00 (0 bytes)` | `$0.00 (1 Go)` |
| Class B | 0 | 2 500 maximum/jour |
| Class C | 3 | 2 500 maximum/jour |
| Class A | non affichée | non affichée |
| Class D | non activée | non plafonnable |

---

## 3. Résultat de l'audit de sécurité

- **Points forts** : aucun bucket ni clé restreinte exposés ; aucun moyen de paiement ; 2FA active ; aucune ressource cloud créée ; Event Notifications inactives ; compte vierge.
- **Risques identifiés** : Master Application Key toujours visible dans la console (usage interdit pour l'application) ; plafonds B2 = limites/notifications sans garantie absolue de coût 0 $ ; Class D non plafonnable ; absence de bucket privé/clés restreintes à ce stade ; aucune configuration `MEDIA_*` dans le backend ; aucun SDK S3/boto3 installé ; aucun code média/cloud dans FastAPI ni Flutter ; `video_player` ne gère ni cache disque, ni HLS, ni reprise hors-ligne ; `ConnectivityService` ne distingue pas Wi-Fi/mobile ; aucun schéma de droits dans MongoDB.
- **Conclusion** : le compte est prêt à recevoir une configuration **après approbation explicite**, avec bucket privé, clés restreintes séparées lecture/écriture, plafonds quotidiens à 0 $ (selon catégories disponibles) et Event Notifications désactivées. Aucun changement appliqué.

---

## 4. Plafonds recommandés (proposition non appliquée)

| Ressource | Recommandation | Conséquence si atteinte |
|---|---|---|
| Stockage | `$0.00/jour` (allocation 10 Go) + budget applicatif 8 Go | uploads bloqués (`403 cap_exceeded`) ; aucun ajout de carte |
| Class A | `$0.00/jour` si disponible ; sinon laisser upload désactivé (`MEDIA_UPLOAD_ENABLED=false`) | écritures bloquées ; lecture non impactée |
| Class B | conserver 2 500/jour + `$0.00/jour` si proposé | lectures bloquées (`403 transaction_cap_exceeded` / `download_cap_exceeded`) |
| Class C | conserver 2 500/jour | gestion/listings bloqués |
| Bande passante download | `$0.00/jour` (allocation 1 Go) + budget applicatif 10 Go/mois | téléchargements bloqués (`403 download_cap_exceeded`) |
| Class D | Event Notifications **désactivées** (non plafonnable) | si activée un jour : 2 500/jour gratuites puis facturation non plafonnable |

Alertes 75 %/100 % conservées ; vérifier l'absence de `No Cap` après application ; propagation jusqu'à 10 minutes ; compteurs réinitialisés à 12:00 AM GMT. Aucun moyen de paiement ne doit être ajouté.

---

## 5. État bucket et clés

- **Bucket** : aucun créé. Cible proposée : bucket privé `sport-energy-media` (`allPrivate`), sans accès public, Event Notifications désactivées.
- **Clés** : aucune créée. Conception proposée :
  - clé lecture runtime (bucket unique, préfixe `media/`, `readFiles` minimum, pas d'écriture/suppression) ;
  - clé écriture admin (préfixe `media/exercises/`, `writeFiles` + `readFiles`, utilisée uniquement par l'outil d'upload) ;
  - clé suppression optionnelle séparée ;
  - Master key jamais utilisée ; secrets uniquement dans `server/.env` non versionné ou gestionnaire de secrets ; rotation planifiée et révocation immédiate en cas d'incident.
- **Aucune clé, aucun secret, aucun identifiant de clé n'a été créé, révélé ou modifié.**

---

## 6. Architecture cloud proposée

- **Flux** : Flutter → FastAPI (JWT) → `MediaStorage` (B2 S3 via boto3) avec URLs signées opaques HMAC à courte durée.
- **Décision de sécurité** : la lecture passe par une passerelle FastAPI `/api/media/stream/{token}` qui proxy les requêtes `Range` vers B2. Les URLs B2 présignées directes, le bucket, l'endpoint et les identifiants de clé ne sont **jamais** exposés à Flutter. Cette décision est documentée comme mise à jour de sécurité par rapport à l'approche presigned direct évoquée dans les documents antérieurs.
- **Stockage** : chemins versionnés immuables `media/exercises/{exercise_id}/{asset_id}/v{version}/video-720p.mp4`, `video-480p.mp4`, `thumbnail.webp`, éventuellement `source.mp4` ; pas de catégorie mutable dans la clé.
- **Streaming recommandé** : phase 1 en MP4 progressif H.264/AAC `faststart` 480p/720p avec HTTP Range ; HLS/ABR envisagé ultérieurement si nécessaire. Le débit cible est modeste et le Range est simple et compatible avec le lecteur existant.
- **Cache Flutter** : service séparé (LRU 500 Mo, nettoyage à 400 Mo, cible 350 Mo, vignettes 50 Mo séparées, versionnement, intégrité SHA-256, reprise, prefetch Wi-Fi opt-in uniquement, indicateurs hors-ligne) ; lecteur existant inchangé par défaut.

---

## 7. Métadonnées MongoDB proposées

Nouvelle collection `exercise_media` (additive, sans toucher aux collections existantes `exercises`, `videos`, `feature_content`) :

- identifiants : `media_id` unique, `exercise_id`, `asset_id`, `version` ;
- métadonnées publiques : titre, description, catégorie, difficulté, muscles, équipement, type, durée, résolution, codec, MIME, taille, variantes, vignette ;
- stockage : `storage_provider=b2`, `storage_bucket`, `storage_key` (jamais de secret) ;
- droits : `rights_status` (`metadata_only`, `pending_verification`, `permission_required`, `authorized_for_reuse`, `rejected`, `expired`), `rights_evidence` (source, titulaire, preuve, portée des permissions, dates), `production_approved` + `production_approved_by/at` ;
- gate strict : lecture autorisée uniquement si `rights_status == "authorized_for_reuse"` **et** `production_approved == true` **et** preuve valide/non expirée **et** objet présent/cohérent ;
- index proposés : `media_id` unique, `(exercise_id, asset_id, version)` unique, index de requête.

---

## 8. Spécification API FastAPI (conception)

Endpoints utilisateur (JWT `require_user`) :

| Méthode | Endpoint | Rôle |
|---|---|---|
| GET | `/api/media/exercises` | Liste paginée des médias approuvés/autorisés |
| GET | `/api/media/exercises/{id}` | Métadonnées publiques |
| GET | `/api/media/exercises/{id}/playback` | URL de lecture temporaire opaque, TTL 300 s par défaut (max 600 s), `Cache-Control: no-store` |
| GET | `/api/media/exercises/{id}/thumbnail` | Vignette versionnée avec ETag / 304 |
| GET | `/api/media/cache/manifest` | Manifeste versionné pour cache Flutter |
| GET/HEAD | `/api/media/stream/{token}` | Passerelle Range opaque vers B2, jeton HMAC vérifié, gate de droits revérifié |

Endpoints admin futurs (non implémentés, après approbation) : quota, uploads (désactivé si `MEDIA_UPLOAD_ENABLED=false`), complétion d'asset, statut migration. Erreurs normalisées (`invalid_media_id`, `invalid_quality`, `invalid_range`, `unauthorized`, `token_expired`, `media_rights_not_allowed`, `media_not_approved`, `media_not_found`, `media_object_missing`, `media_ambiguous`, `media_variant_not_available`, `range_not_satisfiable`, `rate_limited`, `media_quota_exceeded`, `media_cap_reached`, `media_backend_unavailable`). Aucun secret, aucune clé B2, aucune URL signée dans les logs/réponses.

---

## 9. Conception du cache Flutter

- Service `MediaCacheService` séparé, index dédié dans le répertoire cache (ne pas modifier `sport_energy.db`).
- Quotas : 500 Mo média (nettoyage à 80 % = 400 Mo, éviction vers 70 % = 350 Mo), vignettes 50 Mo (40 → 35 Mo), LRU.
- Trois modes distincts : cache de streaming temporaire, téléchargement partiel `.part` avec reprise Range, téléchargement complet épinglé hors-ligne.
- Versionnement par `mediaId + version + quality` via manifeste ; vérification taille + SHA-256 ; corruption → suppression + un seul nouvel essai ; `.part` jamais lu comme complet.
- Reprise de position persistée ; refresh d'URL unique sur 401/403/410/expiration ; backoff borné, aucun retry infini.
- Prefetch Wi-Fi/ethernet uniquement, opt-in, arrêt immédiat si passage sur mobile ; aucun téléchargement automatique sur données mobiles.
- Indicateurs : en ligne, en cache, partiel, disponible hors-ligne, indisponible hors-ligne, version expirée, quota atteint, plafond atteint.
- Proxy local Range optionnel avec repli sur lecture réseau ; extension additive de `VideoPlayerWidget` et `ConnectivityService` ; comportement `videoUrl` existant inchangé.

---

## 10. Situation des droits Pinterest / wger

- **Pinterest** : 406 Pins uniques inventoriés ; 279 `permission_required` (candidats vidéo), 127 `pending_verification`, **0 autorisé**, 0 rejeté ; tous `metadata_only` ; 0 preuve. Aucun téléchargement, aucun rehosting, aucune migration automatique.
- **wger** : 120 clips locaux (1 082 624 067 octets), CC-BY-SA 4.0, auteur Goulart, 119 SHA-256 uniques (1 paire dupliquée), **0 éligible cloud en production** en raison des droits à l'image/publicité et des obligations ShareAlike des dérivés.
- **Conséquence** : l'ingestion cloud est **bloquée** jusqu'à obtention de preuves de droits et validation juridique.

---

## 11. Projections de coûts

Hypothèses : clip 30 s ; 720p ≈ 5,625 Mo (1,5 Mbps), 480p ≈ 3,0 Mo (0,8 Mbps), vignette ≈ 50 Ko ; egress gratuit jusqu'à 3× le stockage moyen mensuel.

| Stockage | Contenu indicatif | Egress gratuit/mois | Lectures 720p/mois | Lectures 480p/mois |
|---|---|---|---|---|
| 2 Go | ~350 clips 720p / ~660 clips 480p / ~230 doubles | 6 Go | ~1 066 | ~2 000 |
| 5 Go | ~880 / ~1 650 / ~575 | 15 Go | ~2 666 | ~5 000 |
| 10 Go | ~1 770 / ~3 300 / ~1 150 | 30 Go | ~5 333 | ~10 000 |

- Dépassement egress (uniquement si carte/solde facturable ajouté, ce qui est exclu) : 10 Go téléchargés → 0,04 $ / 0 $ / 0 $ selon stockage 2/5/10 Go ; 30 Go → 0,24 $ / 0,15 $ / 0 $ ; 60 Go → 0,54 $ / 0,45 $ / 0,30 $.
- Cache Flutter 500 Mo ≈ 88 clips 720p ou 166 clips 480p.
- MP4 progressif ≈ 2–4 transactions Class B par lecture (HLS multiplierait les requêtes).
- **Budget cible : 0 $ strict, aucun moyen de paiement, plafonds actifs + budgets applicatifs 8 Go stockage / 10 Go egress par mois.**

---

## 12. Plan de test (résumé)

- L0 statique (`flutter analyze`, compile) ; L1/L2 backend avec B2 mocké (auth, droits, jeton expiré/altéré/rejoué, ID invalide, média non autorisé, objet manquant, Range 206/416, plafonds simulés, B2 indisponible, redaction) ; L3 Flutter (LRU, épinglés, versions, intégrité, reprise, cache hit/miss, réseau Wi-Fi/mobile, non-régression 130+ tests) ; L4 terrain Infinix HOT 20 (Wi-Fi/4G, seek, cache hit, coupure, mode avion, hors-ligne, rotation, kill, quota, stockage faible, changement réseau).
- Aucun test destructif en production ; aucun plafond réel déclenché ; aucun média non autorisé utilisé ; aucun secret dans les journaux.

---

## 13. Risques restants

| Risque | Statut / parade |
|---|---|
| 0 média autorisé | **Bloquant** : campagne de droits / décision juridique requise avant toute ingestion |
| Absence de garantie officielle de coût 0 $ | Plafonds quotidiens, Event Notifications off, absence de carte, budgets applicatifs, monitoring |
| Class D non plafonnable | Rester désactivée ; ne jamais activer d'Event Notifications |
| Master key visible | Ne jamais l'utiliser ; créer des clés restreintes séparées après approbation |
| Streaming via passerelle FastAPI | Charge serveur/egress à surveiller ; cache Flutter et TTL courts ; HLS/ABR seulement si nécessaire |
| Reprise/cache Android | Tests terrain Infinix ; proxy local optionnel avec repli |
| Dérive de configuration | Gates G0–G4, procédures de rollback et vérifications avant upload |
| Droits à l'image wger / ShareAlike | Décision juridique documentée avant toute éligibilité |

---

## 14. Fichiers créés / mis à jour dans ce lot

Créés (uniquement sous `docs/cloud-media/`) :

1. `docs/cloud-media/BACKBLAZE_LOT_2_SECURITY_AUDIT.md`
2. `docs/cloud-media/BACKBLAZE_CAPS_CONFIGURATION_PROPOSAL.md`
3. `docs/cloud-media/SPORT_ENERGY_CLOUD_MEDIA_ARCHITECTURE.md`
4. `docs/cloud-media/SPORT_ENERGY_FASTAPI_MEDIA_API_SPEC.md`
5. `docs/cloud-media/SPORT_ENERGY_FLUTTER_CACHE_DESIGN.md`
6. `docs/cloud-media/SPORT_ENERGY_MEDIA_MIGRATION_PLAN.md`
7. `docs/cloud-media/SPORT_ENERGY_MEDIA_TEST_PLAN.md`
8. `docs/cloud-media/SPORT_ENERGY_LOT_2_LOT_3_FINAL_REPORT.md`

Aucun rapport antérieur n'a été supprimé ou écrasé.

---

## 15. Confirmation d'absence de modification

- Aucun code Flutter, FastAPI ou Express modifié.
- Aucune collection ou donnée MongoDB modifiée.
- Aucun bucket, aucune clé B2, aucun secret créé, révélé ou modifié ; Master key jamais lue.
- Aucun upload, téléchargement ou migration média effectué.
- Aucun plafond, aucune alerte, aucun paramètre de facturation ou moyen de paiement modifié.
- Aucune configuration ou activation de service payant.
- Aucun Pin Pinterest modifié ; aucune restriction/DRM contourné.
- Fonctionnalité CV inchangée.

---

## 16. Arrêt et prochaine étape

**LOT 2: AUDIT COMPLETE / APPROVAL REQUIRED**
**LOT 3: DESIGN COMPLETE / IMPLEMENTATION NOT STARTED**
**MEDIA MIGRATION: BLOCKED UNTIL RIGHTS VERIFIED**

Travail arrêté après livraison des rapports. Aucune création de ressource cloud, génération d'identifiants, modification de configuration, modification de code applicatif, modification de base de données ou migration média ne sera entreprise avant **approbation explicite** de l'utilisateur. Prochaine étape recommandée : vérification des droits des médias (G0), puis approbation des plafonds, du bucket, des clés et du code (G1+).
