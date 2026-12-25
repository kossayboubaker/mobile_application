# Architecture média gratuite (0 $, sans carte) — Sport Energy

- Date : **24/12/2026**
- Statut : **architecture recommandée + plan d'implémentation LOT 3 — aucun code, aucune ressource cloud, aucun upload, aucune écriture MongoDB effectués.**
- Décision fournisseur : **Backblaze B2** (stockage objet privé, bucket `sport-energy-media`, compte **sans moyen de paiement**), avec **Supabase Storage Free** comme repli pour un mini-catalogue et **Cloudinary/ImageKit Free** uniquement pour de petites vignettes/transformations.
- Décision streaming : **MP4 progressif avec HTTP Range via URLs signées courtes d'abord** ; HLS 480p/720p seulement plus tard, après validation des droits, validation juridique ShareAlike et vérification des budgets de stockage/egress et du comportement des plafonds (les GET de segments HLS étant des opérations Class B gratuites).
- Rappel bloquant : **0 média autorisé pour la production**. Les 406 Pins Pinterest n'ont aucune autorisation (`permission_required` / `pending_verification`), et les 120 clips wger locaux (CC-BY-SA 4.0, 1 082 624 067 octets) ne sont pas éligibles au cloud de production tant que les droits à l'image et les obligations ShareAlike des dérivés HLS ne sont pas réglés (voir `MEDIA_RIGHTS_VERIFICATION_REPORT.md`).

---

## 1. État existant préservé (LOT 0)

L'audit du projet montre déjà des briques fonctionnelles à ne pas remplacer :

| Couche | Élément existant | Usage dans la nouvelle architecture |
|---|---|---|
| Flutter | `lib/models/exercise.dart`, `lib/models/exercise_media.dart` | Modèles existants conservés ; ajout additif d'un modèle de résolution de lecture si nécessaire |
| Flutter | `lib/services/exercise_catalog_repository.dart` | Chargement du catalogue existant inchangé ; le flux vidéo passe par un nouveau service média |
| Flutter | `lib/services/mongo_api_service.dart` | Client HTTP existant avec `baseUrl`, jetons et rafraîchissement 401 ; réutilisé pour les appels `/api/media/...` |
| Flutter | `lib/widgets/common/video_player_widget.dart` | Lecteur existant robuste (`VideoPlayerController.networkUrl`, reprise de position, plein écran, `dispose`) ; extension additive pour cache/résolution d'URL sans casser l'existant |
| Flutter | `lib/services/connectivity_service.dart` | Détection en ligne/hors ligne existante ; extension additive pour distinguer Wi-Fi/mobile si le prefetch Wi-Fi est approuvé |
| Flutter | `pubspec.yaml` | Déjà présents : `path_provider`, `http`, `video_player`, `connectivity_plus`, `crypto`, `uuid`, `sqflite`. Aucune dépendance Flutter obligatoire nouvelle pour le cache |
| Backend | `backend/app/config.py` (`get_settings`), `backend/app/main.py`, `backend/app/errors.py`, `backend/app/security.py` (`require_user`, `require_roles`), `backend/app/db.py` (`get_db`) | Nouvelles variables `MEDIA_*`, nouveau routeur média indépendant, dépendances d'authentification existantes |
| Backend | `backend/app/routers/catalog.py`, `backend/app/routers/athlete_cv.py`, `backend/app/cv/*` | **Non modifiés** dans le plan initial ; le routeur média est additif et isolé |
| Données | `assets/data/exercise_catalog.json`, `data/processed/video_catalog.json`, `data/raw/videos/` | Inventaire local existant conservé ; aucune suppression, aucun upload automatique |
| Base | MongoDB `exercises`, `videos`, `feature_content` | **Non modifiées** ; nouvelle collection dédiée `exercise_media` pour les métadonnées cloud |
| Express | `server/src/server.js` (`/media/videos` public local) | Conservé comme fallback de développement ; ne reçoit aucune clé cloud |

> Les modifications en cours non commitées présentes dans l'arbre de travail avant cette mission sont laissées intactes. Seuls les trois documents de ce dossier ont été créés.

---

## 2. Fournisseur recommandé et capacité attendue

### 2.1 Choix : Backblaze B2 + bucket privé

- Compte B2 **sans carte bancaire** (« No credit card required » sur l'inscription officielle).
- **10 Go de stockage gratuits en permanence**, ~**0,00695 $/Go-mois** au-delà (facturation à l'octet-heure, sans minimum de taille/durée).
- **Egress gratuit jusqu'à 3× le stockage moyen mensuel**, puis 0,01 $/Go. Conséquence importante : le quota gratuit d'egress **augmente avec le volume stocké** :
  - 2 Go de stockage moyen mensuel → ~6 Go/mois de sortie gratuite ;
  - 5 Go de stockage moyen mensuel → ~15 Go/mois ;
  - 10 Go de stockage moyen mensuel → ~30 Go/mois.
- **Class A/B/C (gratuites en pay-as-you-go)** : Class A = écritures/upload (`PutObject`, `UploadPart`, `CreateMultipartUpload`, `DeleteObject`…) ; Class B = téléchargements (`GetObject`, `HeadObject`, requêtes HTTP Range, GET de playlists/segments HLS) ; Class C = listings/gestion (`ListObjectsV2`, `HeadBucket`, `CopyObject`…).
- **Class D** = **Event Notifications uniquement** (appels sortants) : 2 500/jour gratuites puis 0,004 $/10 000. Aucun téléchargement, `GetObject`, Range ou segment HLS n'est Class D. Les plafonds quotidiens **Caps & Alerts** couvrent stockage et Class A/B/C (la doc API mentionne aussi `403 download_cap_exceeded`) ; **ils ne peuvent pas être définis pour Class D**. Au plafond, les requêtes concernées reçoivent un 403 bloquant. Sans plafonds, des charges illimitées peuvent s'accumuler ; la documentation ne garantit pas un coût 0 $ absolu.
- Buckets **`allPrivate`** : chaque téléchargement exige un jeton d'autorisation ; URLs présignées S3 compatibles `boto3` ; jeton de téléchargement B2 limité à un préfixe et à **1 s–604 800 s**.
- **Aucun moyen de paiement ne doit être ajouté**, même pour « débloquer » un test. Les plafonds et alertes doivent être configurés et vérifiés en mode blocage, jamais en mode facturation. Laisser les **Event Notifications désactivées** pour maintenir Class D à zéro.

### 2.2 Capacité de stockage (plafond gratuit : 10 Go)

| Scénario | Stockage estimé | Observation |
|---|---:|---|
| Sources wger seules (actuellement non éligibles) | ~1,08 Go | Tient dans les 10 Go, mais droits bloquants |
| Mini-catalogue approuvé : 20 clips 720p 30 s (~5,625 Mo) + 480p (~3 Mo) + vignettes | ~180–220 Mo | Très confortable |
| Catalogue moyen : 120 clips 720p + 480p + vignettes (masters ~6–10 Mo) | ~1,5–3 Go | Sous 10 Go |
| Catalogue complet avec dérivés HLS | à mesurer | Les variantes, playlists et segments dupliquent les octets ; le stockage total doit rester sous 10 Go |
| Plafond stockage gratuit | 10 Go | Au-delà : comportement sans carte à confirmer en console ; facturé si carte ajoutée |

**Capacité de stockage et capacité de téléchargement sont deux limites distinctes** : 10 Go est le stockage total simultané ; l'egress mensuel gratuit dépend du stockage moyen mensuel.

### 2.2.1 Capacité mensuelle de téléchargement (egress gratuit = 3× stockage moyen)

| Stockage moyen mensuel | Egress gratuit/mois | Vues 720p 30 s (1 500 kbit/s, 5,625 Mo) | Vues 480p 30 s (800 kbit/s, 3,0 Mo) |
|---:|---:|---:|---:|
| 2 Go | 6 Go | ~1 066 | ~2 000 |
| 5 Go | 15 Go | ~2 666 | ~5 000 |
| 10 Go | 30 Go | ~5 333 | ~10 000 |

Hypothèses explicites : unités décimales (1 Go = 1 000 Mo) ; stockage moyen atteint sur tout le cycle de facturation (un upload en milieu de mois réduit la moyenne et le quota gratuit) ; 720p 1 500 kbit/s = 187,5 ko/s ; 480p 800 kbit/s = 100 ko/s ; chiffres **sans cache client, sans vignettes et sans surcoût playlists/segments HLS**. Les sources wger locales (~1,08 Go, non éligibles) donneraient ~3,25 Go/mois, soit ~578 vues 720p ou ~1 083 vues 480p théoriques. Ces chiffres sont des ordres de grandeur à mesurer.

### 2.3 Pourquoi pas HLS au démarrage

- B2 **ne transcode pas** : il faudrait générer 480p/720p, découper les segments, stocker playlists + segments, et signer chaque playlist/segment (ou proxifier FastAPI).
- **Correction d'audit** : les GET de segments et de playlists HLS sont des opérations **Class B gratuites**, pas Class D. Il n'y a **aucun coût Class D par segment** ni plafond de 2 500 Class D/jour lié à la lecture.
- Le coût/réserve réel de HLS vient du **stockage dupliqué** (plusieurs qualités + segments + playlists), de l'**egress** (octets supplémentaires), de la complexité de signature/renouvellement d'URLs et du transcodage.
- Le MP4 progressif avec Range nécessite typiquement **1 à quelques requêtes** par lecture, et `video_player` gère nativement le seek et la lecture partielle.
- **Décision** : concevoir le modèle de métadonnées et l'API pour supporter `variants`/HLS plus tard, mais **implémenter d'abord `streaming_type: "progressive_range"`**. HLS ne sera activé que si : droits validés, décision juridique ShareAlike, budgets stockage/egress mesurés y compris surcoût HLS, Event Notifications désactivées, et test terrain concluant.

---

## 3. Architecture cible

```text
┌──────────────────────────────────────────────────────────────────────┐
│ Flutter (Android — Infinix HOT 20)                                  │
│  ExerciseCatalogRepository / pages existantes                        │
│  VideoPlayerWidget ──► MediaPlaybackResolver (JWT utilisateur)       │
│  MediaCacheService (LRU 500 Mo, nettoyage à 80 %, cache vignettes)   │
│  ConnectivityService (Wi-Fi/mobile, prefetch opt-in)                 │
└───────────────┬──────────────────────────────────────────────────────┘
                │ HTTPS JSON + JWT (jamais de clé stockage)
                ▼
┌──────────────────────────────────────────────────────────────────────┐
│ FastAPI backend (`/api/media/...`)                                   │
│  require_user / require_roles("admin")                               │
│  MediaService : droits, quotas, clés stables, variantes              │
│  MediaStorage (interface) ──► BackblazeB2Storage (boto3, SigV4)      │
│  Quota/ledger applicatif + journalisation sans secret                │
└───────────────┬──────────────────────────────┬───────────────────────┘
                │ lecture métadonnées           │ presign / upload (backend only)
                ▼                               ▼
┌────────────────────────────┐    ┌────────────────────────────────────┐
│ MongoDB Atlas              │    │ Backblaze B2 — bucket privé        │
│ collection `exercise_media`│    │ `sport-energy-media`               │
│ métadonnées uniquement     │    │ media/exercises/.../vN/...         │
│ aucune vidéo binaire       │    │ media/thumbnails/...               │
└────────────────────────────┘    └────────────────────────────────────┘
                                                  ▲
                URL signée courte (GET, Range) ───┘
                Flutter lit directement B2 (pas de proxy vidéo FastAPI par défaut)
```

**Flux de lecture :**

1. Flutter authentifié appelle `GET /api/media/exercises/{exercise_id}/playback?quality=auto`.
2. FastAPI vérifie le JWT (`require_user`), lit `exercise_media` dans MongoDB, vérifie `rights_status == "authorized_for_reuse"` et `production_approved == true`.
3. FastAPI vérifie les quotas/budgets applicatifs et génère une URL GET signée courte (TTL 300–600 s, max configurable 900 s) pour la variante MP4 choisie et la vignette.
4. FastAPI retourne métadonnées + URLs signées + `expiresAt` + `streamingType`. **Aucune clé, aucun secret, aucune clé de stockage brute.**
5. Flutter vérifie le cache local ; en cas de miss, lit l'URL signée via `video_player` (Range natif) ou via le proxy local de cache ; en cas de 403/expiration, redemande une URL à FastAPI (un seul retry).
6. La vignette est mise en cache séparément (petit LRU dédié).

---

## 4. Organisation du bucket et clés stables

Bucket unique privé : **`sport-energy-media`**. Aucun accès public, aucun domaine `r2.dev`/CDN public, pas de listing public.

```text
sport-energy-media/
  media/
    exercises/{category}/{exercise_id}/{asset_id}/v{version}/
      video-720p.mp4
      video-480p.mp4
      thumbnail.webp
      source.mp4                (admin uniquement, jamais exposé au client)
    thumbnails/exercises/{exercise_id}/{asset_id}.webp
  3d-assets/
    characters/{character_id}/v{version}/model.glb
    anatomy/{structure_id}/v{version}/...
    animations/{exercise_id}/{animation_id}/v{version}/...
```

Règles :

- **Jamais de fichier écrasé** : toute mise à jour incrémente `v{version}` ; les anciennes versions peuvent être supprimées après expiration du cache/TTL.
- **Clés stables fournies par le backend** ; Flutter ne construit jamais une clé de stockage et ne voit jamais le bucket.
- Ne placer dans ce bucket que des objets `rights_status = authorized_for_reuse`, `production_approved = true`, avec preuve de droits stockée dans les métadonnées. **Aujourd'hui : 0 objet autorisé → bucket vide.**

---

## 5. Métadonnées MongoDB (métadonnées uniquement)

Nouvelle collection **`exercise_media`** — les collections existantes `exercises`, `videos`, `feature_content` ne sont pas modifiées. Aucun binaire vidéo dans MongoDB.

### 5.1 Schéma proposé

```json
{
  "_id": "ObjectId(...)",
  "media_id": "bench_press_dumbbell_v1",
  "exercise_id": "bench_press_dumbbell",
  "title": "Développé couché haltères",
  "category": "pectoraux",
  "description": "Description validée de l'exercice.",
  "difficulty": "intermediaire",
  "muscles": ["pectoraux", "triceps", "epaules"],
  "equipment": ["halteres", "banc"],
  "thumbnail_storage_key": "media/exercises/pectoraux/bench_press_dumbbell/asset_001/v1/thumbnail.webp",
  "video_storage_key": "media/exercises/pectoraux/bench_press_dumbbell/asset_001/v1/video-720p.mp4",
  "video_format": "mp4",
  "video_duration": 28.4,
  "video_resolution": "1280x720",
  "streaming_type": "progressive_range",
  "variants": [
    {
      "quality": "720p",
      "format": "mp4",
      "mime_type": "video/mp4",
      "storage_key": "media/exercises/pectoraux/bench_press_dumbbell/asset_001/v1/video-720p.mp4",
      "resolution": "1280x720",
      "bitrate_kbps": 1500,
      "size_bytes": 5320000
    },
    {
      "quality": "480p",
      "format": "mp4",
      "mime_type": "video/mp4",
      "storage_key": "media/exercises/pectoraux/bench_press_dumbbell/asset_001/v1/video-480p.mp4",
      "resolution": "854x480",
      "bitrate_kbps": 800,
      "size_bytes": 2840000
    }
  ],
  "rights_status": "authorized_for_reuse",
  "rights": {
    "rights_holder": "Titulaire documenté",
    "authorization_evidence": "reference-preuve",
    "authorized_uses": ["hosting", "streaming", "commercial_display"],
    "authorization_date": "2026-12-24T00:00:00Z",
    "expiration_date": null
  },
  "production_approved": true,
  "storage_provider": "backblaze_b2",
  "storage_bucket": "sport-energy-media",
  "checksum_sha256": "…",
  "created_at": "2026-12-24T00:00:00Z",
  "updated_at": "2026-12-24T00:00:00Z"
}
```

**Statuts de droits autorisés dans le modèle** (exactement ceux du cahier des charges) : `pending_verification`, `permission_required`, `authorized_for_download`, `authorized_for_hosting`, `authorized_for_reuse`, `rejected`, `metadata_only`.

**Règle d'accès** : un média n'est lisible que si `rights_status == "authorized_for_reuse"` **et** `production_approved == true`. Un statut `authorized_for_download` ou `authorized_for_hosting` ne suffit pas pour la diffusion applicative. Les métadonnées seules (`metadata_only`) ne sont jamais exposées comme vidéos.

**Index recommandés** (à créer seulement lors de l'implémentation approuvée) : `media_id` unique, `exercise_id`, `category`, `rights_status`, `production_approved`. Aucune écriture de seed sans sauvegarde préalable et validation.

**Note URL** : ne pas stocker d'URL signée dans MongoDB (elle expire). Stocker les clés ; FastAPI génère les URLs à la demande. Le champ `thumbnail_url` du besoin initial est satisfait côté API par une URL signée calculée à partir de `thumbnail_storage_key` (ou une URL publique uniquement pour un actif externe déjà autorisé et hors bucket privé).

---

## 6. Intégration backend FastAPI

### 6.1 Configuration (variables d'environnement uniquement)

Ajouts prévus dans `backend/app/config.py` (`Settings`, fichier `server/.env` non versionné) :

```text
MEDIA_STORAGE_ENABLED=false
MEDIA_STORAGE_PROVIDER=b2
MEDIA_S3_ENDPOINT_URL=
MEDIA_S3_REGION=
MEDIA_S3_BUCKET=sport-energy-media
MEDIA_S3_KEY_ID=
MEDIA_S3_APPLICATION_KEY=
MEDIA_SIGNED_URL_TTL_SECONDS=600
MEDIA_UPLOAD_ENABLED=false
MEDIA_UPLOAD_MAX_BYTES=104857600
MEDIA_MONTHLY_STORAGE_BUDGET_GB=8.0
MEDIA_MONTHLY_EGRESS_BUDGET_GB=10.0
MEDIA_EVENT_NOTIFICATIONS_ENABLED=false
```

- **Class D** attendue à zéro : elle ne concerne que les Event Notifications (laissées désactivées) et n'est pas plafonnable côté B2 ; un budget Class D lié à la lecture n'a pas lieu d'être. Les budgets applicatifs portent sur le stockage et l'egress mensuels.

- **Jamais** de valeur réelle dans Git, Flutter, logs ou réponses API. Les valeurs par défaut vides gardent le service inactif tant que l'utilisateur n'a pas créé le compte/bucket et approuvé la configuration.
- Choisir les clés B2 avec le **minimum de privilèges** (idéalement une clé backend pour lecture/signature et une clé distincte admin pour upload, toutes deux confinées au bucket).
- `MEDIA_UPLOAD_ENABLED=false` par défaut et `MEDIA_STORAGE_ENABLED=false` tant que rien n'est configuré.

### 6.2 Interface de stockage agnostique

Créer `backend/app/services/media_storage.py` :

- Interface `MediaStorage` : `generate_download_url(key, ttl_seconds, response_disposition=None)`, `generate_upload_url(key, content_type, max_bytes)`, `head_object(key)`, `delete_object(key)`.
- Implémentation `B2S3Storage` via `boto3.client("s3", endpoint_url=..., region_name=..., aws_access_key_id=..., aws_secret_access_key=..., config=Config(signature_version="s3v4", s3={"addressing_style": "path"}))`.
- Le endpoint et la région sont ceux du bucket B2 (ex. `https://s3.<region>.backblazeb2.com` et la région du bucket, fournis par la console après création — **aucune valeur inventée ici**).
- Aucun logging des identifiants, de la clé secrète ni des URLs signées complètes.

### 6.3 Routeur média

Créer `backend/app/routers/media.py`, enregistré dans `backend/app/main.py` avec `prefix="/api"` (comme les routeurs existants).

| Méthode | Endpoint | Auth | Comportement |
|---|---|---|---|
| `GET` | `/api/media/exercises/{exercise_id}` | `require_user` | Retourne les métadonnées publiques d'un média approuvé (sans clés de stockage) ; 404 si inexistant, 403/404 si non approuvé |
| `GET` | `/api/media/exercises/{exercise_id}/playback` | `require_user` | Vérifie droits + quotas, choisit la variante (`quality=auto|480p|720p`), retourne `{mediaId, title, streamingType, duration, variants:[{quality,url,expiresAt,mimeType,sizeBytes}], thumbnail:{url,expiresAt}, rightsNotice}` |
| `GET` | `/api/media/admin/quota` | `require_roles("admin")` | Retourne budgets et usage applicatif estimé (sans secret) |
| `POST` | `/api/media/admin/uploads` | `require_roles("admin")` | Désactivé tant que `MEDIA_UPLOAD_ENABLED=false` ; sinon vérifie droits, MIME, taille, checksum et budget, puis retourne une URL d'upload présignée ou un chemin d'upload backend contrôlé |
| `POST` | `/api/media/admin/assets/{media_id}/complete` | `require_roles("admin")` | Vérifie l'objet uploadé (`head_object`, taille, checksum), valide `ffprobe`/MIME, puis écrit la métadonnée dans `exercise_media` après sauvegarde/validation |

Détails :

- Réponses d'erreur conformes au format existant `{"error": "..."}` de `backend/app/errors.py` (`ApiError`).
- En cas de dépassement du budget backend : `503` avec code métier (`media_quota_exceeded`) et message clair, **jamais d'appel payant automatique ni de retry infini**.
- URLs signées : TTL 300–600 s (max 900 s) ; par défaut B2 S3 presigned GET. Alternative B2 `b2_get_download_authorization` si un jeton de préfixe est nécessaire (validité 1 s–604 800 s, mais préférer des URLs courtes par variante).
- En-têtes de réponse : `Cache-Control: no-store` pour `/playback` ; ne pas journaliser les URLs signées.
- Le streaming vidéo ne transite pas par FastAPI par défaut (Flutter lit l'URL signée B2 directement) pour économiser CPU/bande passante backend. Un proxy FastAPI optionnel pour Range pourra être ajouté plus tard uniquement si B2/le réseau client l'exige (avec plafond de débit et sans buffering complet en mémoire).
- Réutiliser le limiteur existant `backend/app/ratelimit.py` pour protéger `/playback` contre les rafales.

---

## 7. Intégration Flutter

### 7.1 Résolution de lecture

Créer `lib/services/media_playback_service.dart` :

- `Future<MediaPlaybackInfo> resolve(String exerciseId, {String quality = 'auto'})` appelle `MongoApiService` sur `/media/exercises/$exerciseId/playback` avec JWT (le client existant gère déjà 401/refresh).
- Modèle `MediaPlaybackInfo` : `mediaId`, `title`, `streamingType`, `duration`, `variants`, `thumbnailUrl`, `expiresAt`.
- **Aucune URL de stockage en dur**, aucune clé, aucun bucket côté Flutter.
- En cas d'expiration/403 : redemander une URL une seule fois (backoff court), puis afficher l'état hors-ligne/cache si disponible.

### 7.2 Extension de `VideoPlayerWidget`

Conserver le comportement actuel par défaut (`videoUrl` requis, `dispose`, reprise, plein écran). Ajouter des paramètres optionnels :

- `cacheKey` (ex. `mediaId + version + quality`), `mediaId`, `quality`, `onRefreshUrl` (callback asynchrone pour renouveler une URL signée expirée), `cachePolicy` (`stream`, `cacheable`).
- Si `mediaId`/`cacheKey` sont fournis, le widget passe par le cache local ; sinon comportement actuel inchangé.
- Accepter aussi un `Uri` local de fichier pour la lecture hors-ligne complète (`VideoPlayerController.file` dans un chemin dédié, sans casser `networkUrl`).

### 7.3 Cache intelligent

Nouveau service `lib/services/media_cache_service.dart` (chemin applicatif via `path_provider`, aucune permission stockage externe requise) :

- **Index de cache dédié** (fichier JSON atomique ou base SQLite séparée dans le répertoire cache) pour ne pas toucher à la base principale `sport_energy.db` v13. Champs : `cacheKey`, `mediaId`, `version`, `etag`/`sha256` si disponible, `sizeBytes`, `lastAccess`, `complete`, `pinnedOffline`, `filePath`.
- **LRU streaming** : limite par défaut **500 Mo** (configurable), **nettoyage déclenché à 80 %** de la limite (400 Mo) et éviction jusqu'à ~70 % (350 Mo), du plus ancien `lastAccess` au plus récent, jamais les téléchargements complets « pinned ».
- **Cache vignettes séparé** : quota dédié (ex. 50 Mo), clé par `mediaId/version`, affichage immédiat depuis le disque, téléchargement Wi-Fi opportuniste.
- **Cache partiel de segments** : proxy HTTP local optionnel (`LocalMediaCacheServer` sur `127.0.0.1`, port éphémère) qui reçoit les requêtes Range de `video_player`, sert les octets déjà en cache et télécharge uniquement les plages manquantes depuis l'URL signée en flux, par blocs (ex. 1–2 Mo). Chaque bloc n'est enregistré qu'une fois complet et vérifié ; un bloc interrompu est repris par Range après reconnexion. Si le proxy local s'avère instable sur Android, repli contrôlé sur `VideoPlayerController.networkUrl` + cache complet explicite, sans casser la lecture.
- **Invalidation par version** : la clé inclut `v{version}` ; une nouvelle version ne réutilise jamais l'ancien cache ; les anciennes entrées sont évincées naturellement ou purgées.
- **Réutilisation** : si le fichier/bloc est valide (taille/etag/version), aucune nouvelle requête réseau.
- **Prefetch Wi-Fi uniquement, opt-in** : réutiliser `ConnectivityService` en l'étendant pour exposer le type de connexion (Wi-Fi/ethernet vs mobile). Ne jamais précharger de grosse vidéo sur données mobiles sans action explicite de l'utilisateur ; le prefetch se limite aux vignettes et éventuellement au prochain petit clip sur Wi-Fi, dans la limite du quota LRU. Option paramétrable dans les réglages.
- **Changements réseau / interruption** : écouter `ConnectivityService` ; en cas de perte, mettre en pause, conserver la position ; au retour, reprendre via Range et redemander une URL signée si expirée. Backoff exponentiel borné, pas de boucle infinie.
- **Cycle de vie** : libérer le contrôleur vidéo, fermer les flux du proxy local et annuler les téléchargements dans `dispose` ; gérer `AppLifecycleState.paused/resumed` ; ne jamais garder un fichier ouvert après libération.
- **Distinction explicite des modes** :
  - *cache de streaming temporaire* : blocs LRU 500 Mo, évincable, lecture en ligne ;
  - *cache partiel hors-ligne* : blocs conservés pour une vidéo donnée, toujours soumis au LRU global sauf épingle ;
  - *téléchargement hors-ligne complet* : action explicite de l'utilisateur, stocké dans un espace « pinned » séparé (quota dédié, ex. 1 Go configurable), supprimable manuellement, ne compte pas dans l'éviction LRU automatique mais doit respecter un plafond global.

### 7.4 Tests terrain Infinix HOT 20

- Première lecture en 720p et 480p sur Wi-Fi puis 4G (mesurer temps de démarrage, rebuffering, usage data).
- Deuxième lecture identique : vérifier absence de nouvelles requêtes réseau (cache hit) et lecture instantanée.
- Coupure réseau en cours de lecture puis reprise : reprise à la position conservée.
- Expiration d'URL signée en cours de lecture (TTL court de test) : renouvellement unique et reprise.
- Remplissage du cache jusqu'à 400 Mo : vérifier nettoyage à 80 %, conservation des épinglés, intégrité des fichiers.
- Passage Wi-Fi ↔ mobile : aucun prefetch automatique sur mobile, reprise correcte.
- Sortie/retour d'écran, rotation, plein écran, fermeture de page : vérifier `dispose` sans exception ni lecteur fantôme.
- Mesurer stockage applicatif et comparer aux quotas.

---

## 8. Stratégie de streaming

### 8.1 Phase 1 (recommandée) : MP4 progressif + HTTP Range

- Masters encodés H.264/AAC MP4 avec `moov` en début de fichier (`faststart`) pour démarrage rapide et seek.
- Variantes 720p et 480p si le transcodage local est disponible et validé ; le client choisit `auto` (Wi-Fi → 720p, mobile → 480p par défaut, paramétrable).
- FastAPI signe une URL GET B2 courte ; `video_player` émet des requêtes `Range` natives ; B2 renvoie `206 Partial Content`.
- **Le moins coûteux en opérations et le plus simple** : pas de playlists ni de dizaines de segments par vue.

### 8.2 Phase 2 (conditionnelle) : HLS adaptatif 480p/720p

À n'activer que si toutes les conditions sont réunies :

- droits `authorized_for_reuse` et validation production pour chaque média ;
- décision explicite sur les obligations ShareAlike des dérivés (pour wger ou tout contenu tiers) ;
- budget stockage/egress mesuré y compris surcoût HLS ; plafonds B2 vérifiés sans carte (Class D non plafonnable, Event Notifications désactivées) ;
- besoin réel mesuré (rebuffering élevé, variabilité réseau) ;
- pipeline de transcodage testé localement (ex. ffmpeg), stockage versionné des segments, URLs signées par playlist/segment ou proxy FastAPI ;
- test Infinix HOT 20 comparant progressive vs HLS.

Tant que ces conditions ne sont pas remplies, **ne pas imposer HLS**.

### 8.3 Cache HTTP/CDN

- Pas de CDN public payant ni de bucket public. Les URLs signées courtes limitent le partage.
- Le cache client (LRU + vignettes) est le principal levier pour réduire l'egress B2 gratuit.
- Option ultérieure : partenaire CDN compatible B2 à egress gratuit (ex. Fastly/Cloudflare/bunny.net) uniquement après accord explicite et sans ajouter de carte non consentie ; ce n'est pas dans le périmètre actuel.

---

## 9. Sécurité

| Menace | Contrôle |
|---|---|
| Fuite de clés stockage dans l'APK / Git / logs | Clés uniquement dans `server/.env` backend ; jamais dans Flutter, réponses API, journaux ou dépôt ; `.gitignore` vérifié ; rotation possible |
| Accès non autorisé aux vidéos | Bucket `allPrivate` ; JWT obligatoire sur `/api/media/...` ; vérification `rights_status` + `production_approved` ; URLs signées TTL 300–600 s |
| Partage d'URL signée | TTL court ; URLs non journalisées ; `Cache-Control: no-store` sur métadonnées ; expiration rapide ; pas de jeton longue durée par défaut |
| Élévation de privilèges upload | Routes admin via `require_roles("admin")` ; `MEDIA_UPLOAD_ENABLED=false` par défaut ; MIME/taille/checksum validés ; préfixes et identifiants assainis |
| Upload de média non autorisé | Gate de droits obligatoire dans le service média (métadonnée + preuve) ; refus par défaut ; journal d'audit sans secret |
| Injection de chemin / clé | Clés générées côté serveur uniquement ; jamais de concaténation d'entrée client dans une clé |
| Coût involontaire | Pas de moyen de paiement ; Caps & Alerts B2 configurés et vérifiés (hors Class D non plafonnable) ; Event Notifications désactivées ; budgets applicatifs stockage/egress ; plafond taille/upload ; refus 503 au budget ; aucun retry automatique payant |
| Fuite via logs | Redaction des en-têtes `Authorization`, `X-Amz-Signature`, `X-Amz-Credential`, tokens B2, URLs complètes ; logs d'accès minimaux |
| CORS | Mobile natif non concerné ; si build web, origines restreintes via `cors_origins` existant ; jamais `*` sur le stockage |
| Atteinte à la vie privée / droits | Aucun upload Pinterest/wger tant que droits non validés ; preuve et date de droits stockées; retrait possible sur demande |

---

## 10. Limites et montée en charge

- **B2 — plafonds et gratuité** : stockage 10 Go ; egress gratuit = 3× stockage moyen mensuel (6/15/30 Go/mois pour 2/5/10 Go moyens) ; Class A/B/C gratuites, dont téléchargements/Range/HLS (Class B) ; Class D = Event Notifications uniquement (2 500/jour gratuites, non plafonnable). Les plafonds quotidiens renvoient 403 (`transaction_cap_exceeded`, `download_cap_exceeded`, plafond de stockage). Sans plafonds, charges illimitées possibles ; la doc ne garantit pas un coût 0 $ absolu. Au plafond, les opérations échouent ; elles ne doivent pas être interprétées comme une invitation à ajouter une carte.
- **Comportement de repli côté app** : si `/playback` ou B2 renvoie un plafond dépassé, FastAPI retourne 503 `media_quota_exceeded` ; Flutter lit le cache local, affiche un message honnête et ne boucle pas.
- **Surveillance** : `GET /api/media/admin/quota` + suivi console B2 (stockage, egress, plafonds) ; vérification mensuelle avant d'ajouter du contenu ; marge de sécurité (budgets 8 Go stockage, 10 Go egress/mois) ; Event Notifications désactivées (Class D attendue à 0).
- **Migration sans réécriture** : l'interface `MediaStorage` et les clés versionnées rendent le changement de fournisseur possible (ex. Supabase pour un mini-catalogue, ou R2/autre S3 si l'utilisateur accepte plus tard une carte ou un budget). Procédure : copier les objets avec checksum, écrire les nouvelles clés/métadonnées `storage_provider`, tester, basculer la configuration, conserver l'ancien fournisseur en lecture jusqu'à expiration des TTL, puis nettoyage approuvé. Aucun verrouillage propriétaire au-delà de S3.
- **Capacité réelle** : le stockage gratuit est confortable pour quelques Go, mais l'egress gratuit baisse avec le stockage moyen ; un catalogue très consulté avec peu de stockage atteindra les 3× plus vite. Le cache client et la modération des tailles vidéo sont essentiels.

---

## 11. Plan d'implémentation LOT 3 (non exécuté — en attente d'approbation explicite)

### 11.1 Portes d'approbation préalables

1. **Porte 1 — droits** : aucun upload tant que `MEDIA_RIGHTS_VERIFICATION_REPORT.md` ne passe pas à des médias `authorized_for_reuse` + `production_approved=true` (validation juridique des droits à l'image wger et des obligations ShareAlike, ou obtention d'autorisations Pinterest).
2. **Porte 2 — compte/cloud** : création du compte Backblaze B2 **sans carte**, du bucket privé `sport-energy-media`, des clés limitées, et configuration **Caps & Alerts** uniquement après accord explicite. Aucune ressource créée dans ce lot.
3. **Porte 3 — code** : implémentation backend/Flutter sans activer l'upload ni écrire en production MongoDB avant validation des tests et sauvegarde.

### 11.2 Backend

| Fichier | Action | Détail |
|---|---|---|
| `backend/requirements.txt` | Modifier | Ajouter `boto3` (et `botocore` par dépendance) uniquement à l'étape d'implémentation ; vérifier compatibilité |
| `backend/app/config.py` | Modifier | Ajouter les champs `MEDIA_*` avec valeurs par défaut sûres (désactivé, vides) |
| `backend/app/services/__init__.py` | Vérifier | Déjà présent |
| `backend/app/services/media_storage.py` | Créer | Interface + implémentation B2S3, presign GET/PUT, head, delete, gestion d'erreurs sans secret |
| `backend/app/services/media_catalog_service.py` | Créer | Lecture `exercise_media`, gate de droits, sélection variante, calculs de quotas, métadonnées publiques sans clés |
| `backend/app/routers/media.py` | Créer | Endpoints lecture/playback/admin quota/upload désactivé |
| `backend/app/main.py` | Modifier minimalement | `include_router(media.router, prefix="/api")` ; aucune modification des routeurs existants |
| `backend/app/ratelimit.py` | Réutiliser | Limitation sur `/playback` si adapté sans modifier le comportement existant |
| `backend/tests/test_media_api.py` | Créer | Tests auth, droits, presign mocké, quotas, absence de secrets dans réponses/logs, upload désactivé |
| `backend/tests/test_media_storage.py` | Créer | Tests de génération de clés, TTL borné, validation TTL/chemins |

Ne pas toucher : `backend/app/routers/catalog.py`, `athlete_cv.py`, `backend/app/cv/*`, `backend/app/athlete/*`, base MongoDB existante.

### 11.3 MongoDB

- Créer la collection `exercise_media` et ses index uniquement après approbation et sauvegarde.
- Script de validation en `--dry-run` d'abord (lecture seule du JSON catalogue, aucun upload) ; aucune écriture de masse sans revue.
- Ne jamais écrire de média binaire dans MongoDB. Ne pas modifier `exercises`, `videos`, `feature_content` dans cette phase ; un lien additif éventuel côté Flutter se fait par `exercise_id` via `/api/media/...`.

### 11.4 Flutter

| Fichier | Action | Détail |
|---|---|---|
| `lib/models/media_playback_info.dart` | Créer | Modèles `MediaPlaybackInfo`, `MediaVariant`, TTL/expiration |
| `lib/services/media_playback_service.dart` | Créer | Appels authentifiés via `MongoApiService`, résolution, renouvellement unique d'URL |
| `lib/services/media_cache_service.dart` | Créer | Index cache dédié, LRU 500 Mo, nettoyage 80 %, vignettes 50 Mo, épinglés hors-ligne, validation version, stats |
| `lib/services/local_media_cache_server.dart` | Créer | Proxy HTTP local Range optionnel (127.0.0.1) pour cache partiel ; repli sûr si échec |
| `lib/services/connectivity_service.dart` | Modifier additivement | Exposer le type de connexion (Wi-Fi/ethernet/mobile) sans changer `isOnline` |
| `lib/widgets/common/video_player_widget.dart` | Modifier additivement | Paramètres optionnels cache/résolution/refresh ; comportement par défaut inchangé ; `dispose` libère aussi le proxy/cache |
| `lib/widgets/common/sport_image.dart` (ou équivalent) | Modifier si nécessaire | Brancher le cache vignettes sans casser les images existantes |
| `lib/pages/workout/exercice_detail_page.dart` | Modifier minimalement | Passer l'`exercise.id`/`mediaId` et la qualité au lecteur si un média cloud approuvé existe ; conserver le fallback actuel sinon |
| `test/services/media_cache_service_test.dart` | Créer | Tests LRU, seuil 80 %, épinglés, invalidation version, reprise |
| `test/services/media_playback_service_test.dart` | Créer | Tests refresh unique, 403/expiré, absence de secrets |
| `test/widgets/video_player_widget_test.dart` (ou étendre l'existant) | Créer/Étendre | Non-régression lecteur actuel + mode cache |

Aucune nouvelle dépendance Flutter obligatoire : `path_provider`, `http`, `crypto`, `uuid`, `video_player`, `connectivity_plus` sont déjà dans `pubspec.yaml`. Le proxy local utilise `dart:io`.

### 11.5 Administration et pipeline d'upload (plus tard, après droits)

- Script d'administration contrôlé (hors app mobile) : validation du fichier, `ffprobe`, génération MP4 `faststart` 480p/720p, vignette WebP, calcul SHA-256, vérification de la preuve de droits, contrôle du budget, upload via clé admin, écriture métadonnées `rights_status`/`production_approved`.
- Aucun script ne doit télécharger depuis Pinterest ni uploader les clips wger sans décision juridique explicite.
- Preuves de droits conservées hors du bucket public, référencées dans `rights.authorization_evidence` (chemin ou identifiant de document, pas de données personnelles inutiles).

### 11.6 Tests et critères d'acceptation

- `flutter analyze` : 0 problème ; `flutter test` : tous les tests existants (130+) + nouveaux tests passent.
- `pytest backend/tests` : tous les tests existants + nouveaux tests média passent ; tests sans réseau réel (mock boto3).
- Aucun secret dans les réponses API, logs ou dépôt (test dédié + revue).
- Scénarios Infinix HOT 20 de la section 7.4 validés et documentés.
- Aucune régression sur vidéo locale/lecteur existant, CV, MongoDB, Express.
- Aucun upload cloud réel tant que la porte droits n'est pas franchie.

### 11.7 Risques et parades

| Risque | Parade |
|---|---|
| Dépassement du plafond B2 non payant | Budgets backend (503), Caps & Alerts, cache client, pas de prefetch mobile, suivi mensuel |
| HLS trop coûteux en stockage/egress ou complexité de signature | Rester en MP4 progressif ; HLS conditionnel après mesure du surcoût en octets et test terrain (les GET de segments sont Class B gratuites) |
| Droits non validés | Gate de droits bloquant, bucket vide, aucune exception |
| Fuite de secrets | Variables d'environnement backend uniquement, redaction logs, jamais dans Flutter/Git |
| Cache Flutter corrompu / épuise le stockage | Index atomique, vérification de taille/version, LRU 500 Mo, nettoyage à 80 %, épinglés plafonnés |
| Proxy local instable sur Android | Feature flag ; repli `networkUrl` + cache complet explicite ; tests terrain |
| Blocage projet par Supabase | Utiliser Supabase uniquement en repli mini-catalogue ; B2 principal |
| Migration fournisseur | Interface `MediaStorage` + clés S3 standard + procédure documentée |

---

## 12. Sources

- Backblaze B2 — tarification : https://www.backblaze.com/cloud-storage/pricing
- Backblaze B2 — tarification des transactions (Class A/B/C/D) : https://www.backblaze.com/cloud-storage/transaction-pricing
- Backblaze B2 — inscription : https://www.backblaze.com/sign-up/cloud-storage
- Backblaze B2 — plafonds et alertes : https://www.backblaze.com/docs/cloud-storage-data-caps-and-alerts
- Backblaze B2 — créer/gérer les plafonds : https://www.backblaze.com/docs/cloud-storage-create-and-manage-caps-and-alerts
- Backblaze B2 — erreurs API (403, plafonds) : https://www.backblaze.com/docs/cloud-storage-native-api-error-handling-and-status-codes
- Backblaze B2 — conditions d'utilisation (accumulation de frais) : https://www.backblaze.com/company/policy/terms-of-service
- Backblaze B2 — buckets : https://www.backblaze.com/docs/cloud-storage-buckets
- Backblaze B2 — autorisation de téléchargement : https://www.backblaze.com/apidocs/b2-get-download-authorization
- Backblaze B2 — téléchargement par nom (403 `download_cap_exceeded` / `transaction_cap_exceeded`) : https://www.backblaze.com/apidocs/b2-download-file-by-name
- Supabase — tarification : https://supabase.com/pricing
- Supabase — facturation : https://supabase.com/docs/guides/platform/billing-on-supabase
- Documents internes : `FREE_CLOUD_STORAGE_COMPARISON.md`, `FREE_TIER_COST_RISK_REPORT.md`, `MEDIA_RIGHTS_VERIFICATION_REPORT.md`, `CLOUDFLARE_R2_ACCOUNT_AUDIT.md`, `LOT_0_PROJECT_AUDIT.md`.

---

## 13. AUDIT_CORRECTIONS_AND_VERIFIED_ASSUMPTIONS

### 13.1 Corrections (24/12/2026)

| Section antérieure | Erreur | Correction |
|---|---|---|
| §2.1 « Class D = 2 500 appels/jour » | Laissait entendre que les téléchargements étaient Class D. | **Class D = Event Notifications uniquement.** Class B = téléchargements (`GetObject`, `HeadObject`, Range, GET HLS), **gratuite**. Class A = uploads/écritures, Class C = listings/gestion, également gratuites en pay-as-you-go. |
| §2.2 « nombre d'appels Class D critique pour HLS » | Faux : les segments HLS sont Class B. | HLS est déconseillé au démarrage pour **stockage dupliqué, egress, transcodage et complexité de signature**, pas pour un coût Class D par segment. |
| §2.3 « ~19 requêtes Class D/vue, 2 500/jour ≈ 130 vues/jour » | Calcul fondé sur une classification erronée. | Supprimé. Aucun plafond Class D ne s'applique à la lecture ; seuls les octets (stockage/egress) et les plafonds quotidiens éventuels de stockage/transactions Class B comptent. |
| §2.2 « ~30 Go/mois d'egress » sans condition | 30 Go n'est valable qu'avec 10 Go de stockage **moyen mensuel**. | Tableau explicite 2/5/10 Go → 6/15/30 Go/mois, avec hypothèses de débit/durée et distinction stockage vs téléchargement. |
| §6.1 `MEDIA_DAILY_CLASS_D_BUDGET=2000` | Budget Class D lié à la lecture sans objet. | Remplacé par `MEDIA_EVENT_NOTIFICATIONS_ENABLED=false` ; budgets applicatifs sur stockage et egress. |

### 13.2 Hypothèses vérifiées

- Gratuité stockage : 10 Go max, puis 6,95 $/To-mois (~0,00695 $/Go-mois) ; une note de la page transactions indique 0,005 $/Go-mois (écart signalé, estimation conservative retenue).
- Egress gratuit = 3 × stockage moyen mensuel (octets-heures sur le cycle) ; 2/5/10 Go → 6/15/30 Go/mois.
- Hypothèses de lecture : 720p à 1 500 kbit/s = 5,625 Mo pour 30 s → ~1 066 / 2 666 / 5 333 vues/mois ; 480p à 800 kbit/s = 3,0 Mo pour 30 s → ~2 000 / 5 000 / 10 000 vues/mois (sans cache, vignettes ni surcoût HLS).
- Plafonds quotidiens : documentés pour stockage et Class A/B/C ; **pas pour Class D**. Au plafond : 403 bloquant (`transaction_cap_exceeded`, `download_cap_exceeded`, erreur de plafond de stockage). Sans plafond : charges illimitées possibles.
- **Aucune garantie officielle de coût 0 $ absolue** ; le comportement de facturation d'un compte sans carte n'est pas explicitement spécifié dans la documentation consultée (inscription « No credit card required » ; page tarifaire « Credit card or invoice » ; Conditions : les frais d'usage s'accumulent jusqu'à suppression des données/clôture).

### 13.3 Inchangé

Backblaze B2 reste le candidat préféré ; bucket privé `sport-energy-media` ; FastAPI auth + URLs signées ; MongoDB métadonnées uniquement ; Flutter streaming + cache intelligent ; Computer Vision intacte ; gate de droits inchangée (**0 média autorisé, aucun upload**). Aucune ressource, clé, paiement ou réglage de compte n'a été créé ou modifié.
