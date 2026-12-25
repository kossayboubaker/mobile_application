# Spécification API média FastAPI — Sport Energy

- Date : **24/12/2026**
- Statut : **spécification de conception — IMPLÉMENTATION NON DÉMARRÉE**
- Préfixe : `/api` (comme les routeurs existants), routes média sous `/api/media/...`.
- Auth : JWT existant (`Authorization: Bearer <access_token>`), `require_user` ; admin via `require_roles("Administrator","Admin","Superuser")`.
- Références : `backend/app/security.py`, `backend/app/errors.py`, `backend/app/routers/catalog.py`, `backend/app/config.py`.
- **Aucune clé B2, aucun secret, aucun bucket, aucun identifiant de clé B2 ne doit apparaître dans une requête, une réponse ou un journal.**

---

## 1. Conventions générales

### 1.1 Authentification et autorisation

- Tous les endpoints utilisateur exigent un JWT valide (`401` si absent, malformé ou expiré).
- Les endpoints admin (hors périmètre de cette spécification, prévus au plan) exigent un rôle admin ; `403` sinon.
- Les données ne sont servies que si le document `exercise_media` satisfait le gate :
  `rights_status == "authorized_for_reuse"` **et** `production_approved == true` **et** `rights_evidence` valide/non expiré **et** objet présent/cohérent.
- Les médias non approuvés ou inexistants renvoient un `404` générique côté utilisateur pour éviter l'énumération ; les médias existants mais droits non suffisants peuvent renvoyer `403` avec un code générique sans détailler la preuve.

### 1.2 Format d'erreur

Le projet existant renvoie `{"error": "<message>"}` via `ApiError`. Pour les routes média, prévoir une extension additive rétrocompatible :

```json
{
  "error": "Media is not approved for production playback.",
  "code": "media_not_approved"
}
```

- Les routes non média conservent exactement le format existant.
- Aucun secret, chemins locaux sensibles, clé de stockage complète, signature ou message B2 brut ne doit être renvoyé au client.
- Les erreurs B2 sont mappées vers des codes média stables (voir §4).

### 1.3 En-têtes et cache

- `Cache-Control: no-store` sur toutes les réponses JSON contenant une URL de lecture ou des métadonnées sensibles (`/playback`, `/manifest`).
- `Pragma: no-cache` facultatif.
- `ETag` possible sur `/exercises`, `/exercises/{id}`, `/thumbnail`, `/cache/manifest` ; support `If-None-Match` → `304`.
- Les URLs signées ne sont **jamais** journalisées en clair ; journaliser au besoin un identifiant de requête et un hash tronqué du jeton.

### 1.4 Rate limiting

- Limiter `/playback`, `/stream/{token}`, `/cache/manifest`, `/thumbnail` par utilisateur/IP (réutiliser `backend/app/ratelimit.py`).
- Dépassement → `429 Too Many Requests` avec `Retry-After`.
- Aucun retry infini côté client ; backoff borné.

### 1.5 Identifiants et pagination

- `id` accepté : `exercise_id` (ex. `bench_press_dumbbell`) ou `media_id` (ex. `bench_press_dumbbell_001_v1`) ; valider par motif `^[a-zA-Z0-9_-]{1,100}$` ; sinon `400`.
- Pagination : `limit` (défaut 20, max 100), `offset` (défaut 0, ≥ 0). Réponse : `{ "data": [...], "meta": { "total": n, "limit": l, "offset": o } }`.

---

## 2. `GET /api/media/exercises`

Liste paginée des médias approuvés et autorisés.

- **Méthode** : `GET`
- **Authentification** : JWT obligatoire (`require_user`) → `401` si absent/invalide/expiré.
- **Autorisation** : tout utilisateur authentifié ; seuls les médias `authorized_for_reuse` + `production_approved=true` sont retournés.
- **Paramètres de requête** :

| Paramètre | Type | Obligatoire | Description |
|---|---|---|---|
| `category` | string | non | Filtre catégorie (enum contrôlée ou valeur normalisée) |
| `difficulty` | string | non | Filtre difficulté |
| `muscle` | string | non | Filtre groupe musculaire (`target_muscles`) |
| `equipment` | string | non | Filtre équipement |
| `q` | string | non | Recherche texte sur `title`/`description` (max 100 caractères, échappée) |
| `limit` | int | non | Défaut 20, max 100 |
| `offset` | int | non | Défaut 0 |

- **Réponse `200`** :

```json
{
  "data": [
    {
      "mediaId": "bench_press_dumbbell_001_v1",
      "exerciseId": "bench_press_dumbbell",
      "title": "Développé couché aux haltères",
      "description": "Description validée.",
      "category": "pectoraux",
      "difficulty": "intermediaire",
      "targetMuscles": ["pectoraux", "triceps"],
      "equipment": ["halteres", "banc"],
      "mediaType": "video",
      "durationSeconds": 28.4,
      "availableQualities": ["480p", "720p"],
      "thumbnailAvailable": true,
      "version": 1,
      "updatedAt": "2026-12-24T00:00:00Z"
    }
  ],
  "meta": { "total": 1, "limit": 20, "offset": 0 }
}
```

- **Contraintes de sécurité** : ne jamais inclure `storage_key`, `thumbnail_key`, `storage_bucket`, `sha256` complet (sauf si nécessaire au manifeste), URL signée, clé B2 ou preuve de droits détaillée. `rights_status` peut être exposé comme `"authorized"` ou omis.
- **Erreurs** : `400` paramètres invalides (`invalid_parameter`), `401`, `422` validation, `429` rate limit, `503` base/stockage indisponible (`media_backend_unavailable`).

---

## 3. `GET /api/media/exercises/{id}`

Métadonnées publiques d'un média approuvé.

- **Méthode** : `GET`
- **Authentification** : JWT obligatoire (`require_user`).
- **Autorisation** : utilisateur authentifié ; média approuvé/autorisé requis.
- **Paramètres de chemin** : `id` = `exercise_id` ou `media_id` ; motif strict ; `400` si invalide.
- **Réponse `200`** :

```json
{
  "data": {
    "mediaId": "bench_press_dumbbell_001_v1",
    "exerciseId": "bench_press_dumbbell",
    "title": "Développé couché aux haltères",
    "description": "Description validée.",
    "category": "pectoraux",
    "difficulty": "intermediaire",
    "targetMuscles": ["pectoraux", "triceps", "epaules"],
    "equipment": ["halteres", "banc"],
    "mediaType": "video",
    "durationSeconds": 28.4,
    "resolution": "1280x720",
    "codec": "h264/aac",
    "mimeType": "video/mp4",
    "fileSize": 5320000,
    "streamingType": "progressive_range",
    "availableQualities": ["480p", "720p"],
    "thumbnailAvailable": true,
    "version": 1,
    "createdAt": "2026-12-24T00:00:00Z",
    "updatedAt": "2026-12-24T00:00:00Z"
  }
}
```

- **Contraintes de sécurité** : pas de clé de stockage, pas de preuve de droits complète, pas d'URL signée stockée. Si plusieurs assets/versions existent pour un `exercise_id`, retourner la version approuvée active (ou `409 ambiguous_media` si ambiguïté non résolue côté serveur).
- **Erreurs** : `400` (`invalid_media_id`), `401`, `403` (`media_rights_not_allowed` / `media_not_approved`), `404` (`media_not_found` générique), `409` (`media_ambiguous`), `429`, `503`.

---

## 4. `GET /api/media/exercises/{id}/playback`

Génère une URL de lecture temporaire et opaque.

- **Méthode** : `GET`
- **Authentification** : JWT obligatoire (`require_user`).
- **Autorisation** : utilisateur authentifié + gate complet des droits et de `production_approved` ; vérifie existence/cohérence de l'objet (ou cache de vérification serveur) ; quotas applicatifs.
- **Paramètres de requête** :

| Paramètre | Type | Obligatoire | Description |
|---|---|---|---|
| `quality` | enum `auto`/`480p`/`720p` | non | Défaut `auto` ; `auto` choisit selon configuration/qualité disponible ; ne jamais demander une qualité non approuvée |
| `network` | enum `wifi`/`mobile`/`unknown` | non | Indice optionnel pour `auto` (défaut `unknown` → 480p si disponible) |

- **Traitement serveur** :
  1. Valider `id` et `quality`.
  2. Charger `exercise_media` ; vérifier le gate de droits (`authorized_for_reuse`, `production_approved`, preuve valide/non expirée, `authorized_uses` couvre hosting/streaming/reuse).
  3. Vérifier le quota applicatif (stockage/egress/plafond journalier estimé) ; si dépassé → `503` `media_quota_exceeded` (aucun retry automatique payant).
  4. Choisir la variante (480p/720p) ; vérifier `storage_key`/`sha256`/`file_size`.
  5. Générer un jeton opaque signé HMAC (secret FastAPI dédié, jamais une clé B2) avec `mediaId`, `exerciseId`, `variant`, `version`, `sha256`, `exp`, `nonce`, `sub`/session ; TTL par défaut **300 s**, maximum **600 s** (configurable).
  6. Retourner l'URL de la passerelle FastAPI `/api/media/stream/{token}` (jamais d'URL B2, jamais de clé/bucket).
- **Réponse `200`** :

```json
{
  "data": {
    "mediaId": "bench_press_dumbbell_001_v1",
    "exerciseId": "bench_press_dumbbell",
    "streamingType": "progressive_range",
    "durationSeconds": 28.4,
    "selectedQuality": "480p",
    "variant": {
      "quality": "480p",
      "mimeType": "video/mp4",
      "resolution": "854x480",
      "sizeBytes": 2840000,
      "bitrateKbps": 800,
      "sha256": "64-hex-characters"
    },
    "playbackUrl": "https://api.example.invalid/api/media/stream/opaque-signed-token",
    "expiresAt": "2026-12-24T18:05:00Z",
    "ttlSeconds": 300,
    "thumbnail": {
      "url": "https://api.example.invalid/api/media/exercises/bench_press_dumbbell/thumbnail",
      "expiresAt": "2026-12-24T18:05:00Z"
    },
    "rightsNotice": "Contenu autorisé pour Sport Energy — usage interne applicatif."
  }
}
```

- **En-têtes** : `Cache-Control: no-store`, `Pragma: no-cache`.
- **Contraintes de sécurité** :
  - URL temporaire signée, non journalisée, non stockée en MongoDB, non partagée dans les métadonnées.
  - Aucun secret B2, aucun identifiant de clé, aucune signature S3.
  - Lier le jeton au média + variante + version + expiration ; un jeton ne doit pas donner accès à un autre média.
  - Optionnel : lier au `sub`/session ; à la validation, vérifier une éventuelle correspondance si le jeton est utilisé avec JWT (la passerelle peut accepter le jeton seul, courte durée).
- **Erreurs** :
  - `400 invalid_quality` / `invalid_media_id`
  - `401` JWT absent/invalide/expiré
  - `403 media_rights_not_allowed` (droit insuffisant/expiré), `media_not_approved`
  - `404 media_not_found` (inexistant ou non approuvé, générique)
  - `409 media_variant_not_available`
  - `410 media_object_missing` (métadonnée présente mais objet B2 absent) ou `404` générique
  - `429 rate_limited`
  - `503 media_cap_reached` (plafond B2 stockage/download/transaction), `media_quota_exceeded`, `media_backend_unavailable` (B2 503)

---

## 5. `GET /api/media/exercises/{id}/thumbnail`

Sert la vignette versionnée du média via la passerelle FastAPI.

- **Méthode** : `GET`
- **Authentification** : JWT obligatoire (`require_user`) ; la vignette est soumise au même gate de droits que la vidéo (pas de fuite d'un média non approuvé).
- **Autorisation** : utilisateur authentifié + média approuvé/autorisé.
- **Paramètres** : `id` (exercise_id/media_id) ; `If-None-Match` optionnel.
- **Réponse `200`** : binaire image (`image/webp` ou `image/jpeg`), en-têtes `Content-Type`, `Content-Length`, `ETag`, `Cache-Control: private, max-age=3600`, `X-Content-Type-Options: nosniff`. (Variante possible : `302` vers une URL opaque signée courte ; privilégier le flux direct pour ne pas exposer de nouvelle URL.)
- **Réponse `304`** : si `If-None-Match` correspond.
- **Contraintes de sécurité** : pas de clé/bucket B2 dans les en-têtes ; taille maximale de vignette bornée (ex. 1 Mo) ; ne pas servir un objet hors du préfixe `media/` ; validation du type MIME.
- **Erreurs** : `400 invalid_media_id`, `401`, `403`, `404 media_not_found`, `409`, `429`, `503`.

---

## 6. `GET /api/media/cache/manifest`

Manifeste versionné pour le cache Flutter (invalidation et prefetch contrôlé).

- **Méthode** : `GET`
- **Authentification** : JWT obligatoire (`require_user`).
- **Autorisation** : utilisateur authentifié ; uniquement les médias `authorized_for_reuse` + `production_approved=true`.
- **Paramètres de requête** :

| Paramètre | Type | Obligatoire | Description |
|---|---|---|---|
| `since` | ISO 8601 string | non | Retourne les entrées modifiées depuis cette date (ou tout si absent) |
| `category` | string | non | Filtre optionnel |
| `limit` | int | non | Défaut 100, max 500 |
| `offset` | int | non | Défaut 0 |

- **Réponse `200`** (ou `304` avec `If-None-Match`) :

```json
{
  "schemaVersion": 1,
  "generatedAt": "2026-12-24T18:00:00Z",
  "data": [
    {
      "mediaId": "bench_press_dumbbell_001_v1",
      "exerciseId": "bench_press_dumbbell",
      "version": 1,
      "updatedAt": "2026-12-24T00:00:00Z",
      "cacheKey": "bench_press_dumbbell_001_v1:v1",
      "variants": [
        {
          "quality": "480p",
          "sizeBytes": 2840000,
          "sha256": "64-hex-characters",
          "mimeType": "video/mp4"
        },
        {
          "quality": "720p",
          "sizeBytes": 5320000,
          "sha256": "64-hex-characters",
          "mimeType": "video/mp4"
        }
      ],
      "thumbnail": {
        "cacheKey": "bench_press_dumbbell_001_v1:v1:thumb",
        "sizeBytes": 51200,
        "sha256": "64-hex-characters",
        "mimeType": "image/webp"
      },
      "streamingType": "progressive_range"
    }
  ],
  "meta": { "total": 1, "limit": 100, "offset": 0 }
}
```

- **Contraintes de sécurité** : aucune URL de lecture signée, aucune clé de stockage, aucun secret ; le manifeste ne contient que des identifiants de version et checksums nécessaires à la vérification d'intégrité. `Cache-Control: private, no-store` ou cache HTTP privé court.
- **Erreurs** : `400`, `401`, `429`, `503` (`media_backend_unavailable`).

---

## 7. `GET /api/media/stream/{token}` — passerelle de lecture

Cible des `playbackUrl`. Ce endpoint ne prend pas de JWT utilisateur (le jeton signé porte l'autorisation courte) ou peut accepter un JWT optionnel selon implémentation ; il ne doit jamais accepter de clé B2.

- **Méthode** : `GET` (et `HEAD` si nécessaire pour les métadonnées).
- **Authentification** : jeton opaque signé HMAC, vérifié côté serveur : signature, `exp`, `nonce`, média/variante/version, cohérence avec `exercise_media`, gate de droits toujours valide (révoquer un média invalide le jeton).
- **Autorisation** : passage uniquement pour le média/variante encodés ; aucune redirection vers une URL B2 contenant une signature ; lecture B2 côté serveur.
- **En-têtes de requête** : `Range: bytes=start-end` (plage unique ; pas de multipart ranges). Toute autre plage → `416` ou `400`.
- **Réponse `200`** : flux complet si pas de Range ; en-têtes `Content-Type`, `Content-Length`, `Accept-Ranges: bytes`, `ETag`, `Cache-Control: private, no-store` (ou cache local autorisé selon décision).
- **Réponse `206 Partial Content`** : `Content-Range: bytes start-end/total`, `Content-Length` de la plage, mêmes en-têtes de type/accept ranges.
- **Traitement** : appeler B2 via `GetObject` avec `Range` (boto3 S3) ou `b2_download_file_by_name` ; streamer par blocs (ne jamais charger un fichier de plusieurs Mo entièrement en mémoire) ; timeouts ; fermer la connexion proprement.
- **Erreurs** : `400 invalid_token`/`invalid_range`, `401` jeton invalide/expiré, `403 media_rights_not_allowed` (droits révoqués/expirés) ou `media_cap_reached`, `404 media_object_missing`, `416 range_not_satisfiable`, `429 rate_limited`, `503 media_backend_unavailable` (B2 503, backoff). Ne jamais renvoyer de secret B2 ni de message interne brut.
- **Contraintes de sécurité** : vérifier que la clé demandée correspond exactement au `storage_key` du document et au préfixe `media/` ; refuser toute traversée ; ne pas journaliser le jeton complet.

---

## 8. Tableau récapitulatif des codes d'erreur média

| Code HTTP | Code machine | Cas d'usage |
|---|---|---|
| 400 | `invalid_media_id` | Identifiant non conforme |
| 400 | `invalid_quality` / `invalid_range` | Qualité ou plage invalide |
| 401 | `unauthorized` / `token_expired` | JWT ou jeton signé absent/invalide/expiré |
| 403 | `media_rights_not_allowed` | Droits insuffisants/révoqués/expirés |
| 403 | `media_not_approved` | `production_approved=false` |
| 404 | `media_not_found` | Média inexistant ou non approuvé (générique) |
| 404 | `media_object_missing` | Métadonnée sans objet B2 |
| 409 | `media_ambiguous` / `media_variant_not_available` | Conflit de version/variante |
| 416 | `range_not_satisfiable` | Plage HTTP invalide |
| 429 | `rate_limited` | Trop de requêtes |
| 503 | `media_quota_exceeded` | Budget applicatif atteint |
| 503 | `media_cap_reached` | Plafond B2 atteint (`download_cap_exceeded`, `transaction_cap_exceeded`, `cap_exceeded`) |
| 503 | `media_backend_unavailable` | B2/MongoDB indisponible (503 B2, timeout) |

---

## 9. Endpoints admin futurs (non implémentés, après approbation)

| Méthode | Endpoint | Auth | Description |
|---|---|---|---|
| `GET` | `/api/media/admin/quota` | `require_roles("admin")` | Budgets et usage estimé (stockage, egress, compteurs), sans secret |
| `POST` | `/api/media/admin/uploads` | `require_roles("admin")` | Désactivé si `MEDIA_UPLOAD_ENABLED=false` ; sinon validation droits/MIME/taille/checksum et upload contrôlé |
| `POST` | `/api/media/admin/assets/{media_id}/complete` | `require_roles("admin")` | Vérifie l'objet (`head`, taille, SHA-256), valide ffprobe/MIME, écrit `exercise_media` après sauvegarde/validation |
| `GET` | `/api/media/admin/migration/status` | `require_roles("admin")` | État de la migration et des droits (lecture seule) |

**Aucun upload tant que 0 média autorisé.** `MEDIA_UPLOAD_ENABLED=false` par défaut.

---

## 10. Configuration backend proposée (non appliquée)

Ajouts futurs dans `backend/app/config.py`, valeurs par défaut sûres :

```text
MEDIA_STORAGE_ENABLED=false
MEDIA_UPLOAD_ENABLED=false
MEDIA_STORAGE_PROVIDER=b2
MEDIA_S3_ENDPOINT_URL=
MEDIA_S3_REGION=
MEDIA_S3_BUCKET=sport-energy-media
MEDIA_S3_READ_KEY_ID=
MEDIA_S3_READ_APPLICATION_KEY=
MEDIA_S3_WRITE_KEY_ID=
MEDIA_S3_WRITE_APPLICATION_KEY=
MEDIA_STREAM_SIGNING_SECRET=
MEDIA_PLAYBACK_URL_TTL_SECONDS=300
MEDIA_PLAYBACK_URL_MAX_TTL_SECONDS=600
MEDIA_UPLOAD_MAX_BYTES=104857600
MEDIA_MONTHLY_STORAGE_BUDGET_GB=8.0
MEDIA_MONTHLY_EGRESS_BUDGET_GB=10.0
MEDIA_EVENT_NOTIFICATIONS_ENABLED=false
```

- Les clés réelles ne sont jamais dans le dépôt ; `server/.env` non versionné ou gestionnaire de secrets.
- `MEDIA_STORAGE_ENABLED=false` et `MEDIA_UPLOAD_ENABLED=false` tant que l'utilisateur n'a pas approuvé et créé les ressources.
- Les noms de variables sont indicatifs ; aucune de ces variables n'existe actuellement dans le code (vérifié : `backend/app/config.py` n'a aucun champ média/B2).

---

## 11. Tests d'API attendus (résumé ; détail dans le plan de test)

- Auth absente/expirée/refusée ; rôles admin.
- URL signée expirée, altérée, rejouée sur un autre média.
- ID invalide, média inexistant, média non approuvé, droits expirés.
- Objet B2 manquant ou checksum incohérent.
- Range valide (206), plage invalide (416), reprise interrompue.
- Plafonds B2 simulés (403) et quotas applicatifs (503).
- B2 indisponible (503) avec backoff borné.
- Absence de secrets/clés dans toutes les réponses et logs.
