# Architecture média cloud Sport Energy — Backblaze B2

- Date : **24/12/2026**
- Statut : **LOT 3: DESIGN COMPLETE / IMPLEMENTATION NOT STARTED**
- Mode : conception documentaire uniquement. **Aucun code modifié, aucun bucket créé, aucune clé créée, aucun upload, aucune écriture MongoDB, aucune configuration B2 modifiée.**
- Blocage actif : **MEDIA MIGRATION: BLOCKED UNTIL RIGHTS VERIFIED** — 0 média autorisé pour la production.

---

## 1. Architecture cible

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ Flutter (Android — Infinix HOT 20)                                      │
│  Pages existantes / ExerciseCatalogRepository / VideoPlayerWidget       │
│  MediaPlaybackService (JWT utilisateur via MongoApiService)             │
│  MediaCacheService (LRU 500 Mo, vignettes séparées, hors-ligne)         │
│  ConnectivityService (en ligne + Wi-Fi/mobile pour prefetch opt-in)     │
│  Aucune clé B2, aucun bucket, aucun endpoint B2                         │
└───────────────────────────────┬─────────────────────────────────────────┘
                                │ HTTPS JSON + JWT + URL de lecture signée opaque
                                ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ FastAPI (`/api/media/...`)                                              │
│  require_user / require_roles("admin")                                  │
│  - Authentification et autorisation                                     │
│  - Validation des droits + production_approved                          │
│  - URLs de lecture signées opaques, expiration courte                   │
│  - Passerelle de streaming Range (proxy B2, aucun secret exposé)        │
│  - Quotas et suivi d'usage applicatif                                   │
│  - Métadonnées et gestion d'erreurs cohérente                           │
│  MediaStorage (interface) → B2S3Storage (boto3/SigV4, backend only)     │
└───────────────┬───────────────────────────────┬─────────────────────────┘
                │ métadonnées (jamais de binaire)│ lecture/écriture serveur
                ▼                               ▼
┌──────────────────────────────┐   ┌────────────────────────────────────┐
│ MongoDB (`sport_energy`)     │   │ Backblaze B2 — bucket privé        │
│ collection `exercise_media`  │   │ `sport-energy-media`               │
│ métadonnées + droits + clés  │   │ `media/exercises/{exercise_id}/...`│
│ Aucune vidéo binaire         │   │ Aucun accès public                 │
└──────────────────────────────┘   └────────────────────────────────────┘
```

### 1.1 Répartition des responsabilités

| Composant | Responsabilités |
|---|---|
| **Flutter** | Lecture vidéo, streaming via URL temporaire, reprise de position, cache intelligent et nettoyage LRU, cache vignettes séparé, prefetch Wi-Fi uniquement opt-in, comportement selon connectivité, indicateurs hors-ligne. **Ne reçoit jamais** de clé B2, secret, bucket ou identifiant de clé. |
| **FastAPI** | Authentification JWT (`require_user`), autorisation par rôle (`require_roles`), validation des droits et de `production_approved`, génération d'URLs de lecture temporaires, expiration, contrôle d'accès à chaque requête de flux, quotas et monitoring d'usage, métadonnées publiques sans clés de stockage, passerelle Range vers B2, gestion d'erreurs sans secret. |
| **MongoDB** | Métadonnées uniquement : droits, références de stockage (`storage_key`, `thumbnail_key`), variantes, checksums, versions. **Jamais de binaire vidéo/image.** |
| **Backblaze B2** | Stockage objet privé des médias approuvés. Bucket `allPrivate`, clés restreintes lecture/écriture, Event Notifications désactivées. |
| **Express (fallback)** | Conservé tel quel pour `/media/videos` local et le développement. Aucune clé cloud, aucune régression. |
| **Computer Vision** | **Intacte** : `backend/app/routers/athlete_cv.py`, `backend/app/cv/*` et les services Flutter associés ne sont pas modifiés par le pipeline média. |

### 1.2 Décision de sécurité sur les URLs de lecture (mise à jour du design antérieur)

Le document antérieur `FREE_MEDIA_ARCHITECTURE.md` proposait par défaut des **URLs présignées B2/S3 directes** (Flutter lit B2 directement). La présente conception **retient d'abord une URL signée opaque pointant vers la passerelle FastAPI** (`/api/media/stream/{token}`), pour respecter strictement l'exigence : *« Playback URLs must be temporary and must never reveal B2 credentials. »*

| Option | Avantages | Inconvénients / risques | Décision |
|---|---|---|---|
| **A. URL opaque FastAPI → passerelle Range → B2** (recommandée) | Aucun endpoint/bucket/key ID B2 dans l'URL ; révocation/contrôle d'accès à chaque requête ; quota/audit centralisés ; changement de fournisseur transparent | Bande passante et CPU FastAPI supportés par le serveur ; nécessite un backend joignable et un streaming sans buffer complet | **Retenue pour la première implémentation** |
| B. URL présignée S3 B2 directe | Egress/CPU backend réduits ; lecture directe B2 | L'URL contient une signature et un identifiant de clé temporaires ; moins de contrôle par requête ; fuite possible jusqu'à expiration | Alternative ultérieure si mesure de charge le justifie, avec TTL court (≤ 300 s) et après approbation |
| C. Jeton B2 `b2_get_download_authorization` | Limité à un préfixe et 1 s–604 800 s ; lecture directe B2 | Jeton B2 dans l'URL ; TTL max très long ; nécessite capability `shareFiles` ; contrôle par requête limité | Non retenu par défaut |

**Forme de l'URL de lecture :**

```text
GET /api/media/stream/{opaqueSignedToken}
HTTP → FastAPI valide signature HMAC + expiration + média + droits + variante → lit B2 via boto3 GetObject/Range → renvoie 200/206
```

- Le jeton opaque encode `mediaId`, `exerciseId`, `variant`, `version`, `sha256`, `exp`, `nonce`, éventuellement `sub`/session, signé avec un secret FastAPI dédié (`MEDIA_STREAM_SIGNING_SECRET`), jamais avec une clé B2.
- Aucun identifiant de clé B2, aucune signature S3, aucun bucket B2 dans la réponse.
- `Cache-Control: no-store` sur `/playback` et réponses JSON ; l'URL expire par défaut après **300 s** (maximum configurable **600 s**), le temps de démarrer/renouveler la lecture.

---

## 2. Points d'intégration vérifiés dans le code existant

| Couche | Élément existant | Usage futur (additif, aucun changement dans ce lot) |
|---|---|---|
| Flutter | `lib/models/exercise.dart`, `lib/models/exercise_media.dart` | Modèles conservés ; ajout futur de `media_playback_info.dart` |
| Flutter | `lib/services/exercise_catalog_repository.dart` | Chargement du catalogue inchangé ; résolution média via nouveau service |
| Flutter | `lib/services/mongo_api_service.dart` | Client HTTP/JWT existant avec refresh 401 ; réutilisé pour `/api/media/...` |
| Flutter | `lib/widgets/common/video_player_widget.dart` | Lecteur existant (`networkUrl`, reprise en mémoire, plein écran, retry, `dispose`) conservé ; extension additive future pour cache/rafraîchissement d'URL |
| Flutter | `lib/services/connectivity_service.dart` | Expose déjà en ligne/hors ligne ; extension additive future pour Wi-Fi/mobile |
| Flutter | `pubspec.yaml` | `path_provider`, `http`, `crypto`, `videoplayer`, `connectivity_plus`, `sqflite` déjà présents ; aucune dépendance obligatoire nouvelle |
| FastAPI | `backend/app/config.py` | Aucun champ B2/S3 actuellement ; ajout futur de variables `MEDIA_*` avec valeurs par défaut sûres |
| FastAPI | `backend/app/main.py` | Ajout futur d'un routeur média isolé préfixé `/api` ; routeurs existants inchangés |
| FastAPI | `backend/app/security.py` | Réutiliser `require_user` et `require_roles("Administrator","Admin","Superuser")` |
| FastAPI | `backend/app/errors.py` | Conserver le format `{"error": ...}` ; extension additive documentée pour code machine |
| FastAPI | `backend/app/ratelimit.py` | Limiter `/playback`, `/stream`, `/cache/manifest` |
| FastAPI | `backend/app/routers/catalog.py`, `athlete_cv.py`, `backend/app/cv/*` | **Ne pas modifier** par le pipeline média |
| MongoDB | `exercises` (958), `videos` (120), `feature_content` (1 039) | **Ne pas modifier** ; nouvelle collection `exercise_media` |
| Express | `server/src/server.js` (`/media/videos` statique) | Conservé sans clé cloud |

---

## 3. Organisation du stockage B2

### 3.1 Évaluation de la structure proposée

Structure proposée initiale :

```text
exercises/{category}/{exercise_id}/video.mp4
thumbnails/{exercise_id}/thumbnail.jpg
metadata/{exercise_id}.json
```

| Point | Évaluation | Recommandation |
|---|---|---|
| `exercises/{category}/{exercise_id}/video.mp4` | **Catégorie dans la clé** : la catégorie est une métadonnée modifiable ; un renommage casserait les clés et le cache. Un seul fichier `video.mp4` non versionné empêche l'invalidation sûre du cache et l'écrasement contrôlé. | Retirer `category` de la clé ; ajouter `asset_id` et `v{version}` ; nommer la variante (`video-720p.mp4`, `video-480p.mp4`). |
| `thumbnails/{exercise_id}/thumbnail.jpg` | Séparer les vignettes du dossier versionné complique l'invalidation atomique de version. JPEG acceptable mais WebP plus léger. | Placer la vignette dans le même dossier versionné que la vidéo : `.../v{version}/thumbnail.webp`. |
| `metadata/{exercise_id}.json` | Duplique la source de vérité MongoDB et peut diverger ; un JSON par exercice non versionné peut être écrasé. | **MongoDB `exercise_media` est la source de vérité** ; ne pas stocker `metadata/*.json` par défaut. Optionnellement, un snapshot immuable d'audit versionné. |
| Bucket privé | Obligatoire. | Bucket unique **`sport-energy-media`**, `allPrivate`, sans accès public ni domaine public. |

### 3.2 Structure recommandée

```text
sport-energy-media/
  media/
    exercises/{exercise_id}/{asset_id}/v{version}/
      video-720p.mp4          (H.264/AAC, faststart)
      video-480p.mp4          (optionnel, H.264/AAC, faststart)
      thumbnail.webp          (vignette de la version)
      poster.jpg              (optionnel)
      source.mp4              (admin uniquement, jamais exposé au client)
  metadata/
    exercises/{exercise_id}/{asset_id}/v{version}.json   (optionnel, snapshot d'audit immuable)
```

**Règles :**

- **Aucun écrasement** : toute modification incrémente `version` (`v1`, `v2`, …). Les anciennes versions sont conservées jusqu'à expiration du cache/TTL puis supprimées par une procédure approuvée.
- **Clés générées côté serveur uniquement** : aucune concaténation d'entrée client, aucun `..`, aucune clé menant hors du préfixe `media/`.
- **Cache stable** : la clé de cache Flutter inclut `mediaId + v{version} + quality` ; une nouvelle version n'utilise jamais l'ancien cache.
- **Métadonnées** : `storage_key`, `thumbnail_key`, `sha256`, `file_size`, `resolution`, `codec` sont dans MongoDB ; Flutter ne voit jamais ces clés brutes.
- **Contenu autorisé uniquement** : 0 objet aujourd'hui, car 0 média `authorized_for_reuse` + `production_approved=true`.

---

## 4. Modèle de métadonnées MongoDB

### 4.1 Collection dédiée

Nouvelle collection **`exercise_media`** dans `sport_energy`. Les collections existantes ne sont pas modifiées. Aucune écriture n'est effectuée dans ce lot.

### 4.2 Document proposé

```json
{
  "schema_version": 1,
  "media_id": "bench_press_dumbbell_001_v1",
  "exercise_id": "bench_press_dumbbell",
  "asset_id": "001",
  "version": 1,
  "title": "Développé couché aux haltères",
  "description": "Description validée de l'exercice.",
  "category": "pectoraux",
  "difficulty": "intermediaire",
  "target_muscles": ["pectoraux", "triceps", "epaules"],
  "equipment": ["halteres", "banc"],
  "media_type": "video",
  "storage_provider": "backblaze_b2",
  "storage_bucket": "sport-energy-media",
  "storage_key": "media/exercises/bench_press_dumbbell/001/v1/video-720p.mp4",
  "thumbnail_key": "media/exercises/bench_press_dumbbell/001/v1/thumbnail.webp",
  "duration_seconds": 28.4,
  "resolution": "1280x720",
  "codec": "h264/aac",
  "file_size": 5320000,
  "mime_type": "video/mp4",
  "sha256": "64-hex-characters",
  "streaming_type": "progressive_range",
  "variants": [
    {
      "quality": "720p",
      "storage_key": "media/exercises/bench_press_dumbbell/001/v1/video-720p.mp4",
      "resolution": "1280x720",
      "bitrate_kbps": 1500,
      "file_size": 5320000,
      "mime_type": "video/mp4",
      "sha256": "64-hex-characters"
    }
  ],
  "rights_status": "authorized_for_reuse",
  "rights_evidence": {
    "rights_holder": "Titulaire documenté",
    "evidence_ref": "docs/rights/... (référence archivée, pas de données personnelles inutiles)",
    "authorized_uses": ["hosting", "streaming", "reuse", "commercial_display"],
    "authorization_date": "2026-12-24T00:00:00Z",
    "expiration_date": null,
    "scope": ["store", "host", "redistribute"],
    "verified_by": "admin",
    "verification_date": "2026-12-24T00:00:00Z"
  },
  "production_approved": true,
  "production_approved_by": "admin",
  "production_approved_at": "2026-12-24T00:00:00Z",
  "created_at": "2026-12-24T00:00:00Z",
  "updated_at": "2026-12-24T00:00:00Z"
}
```

**Champs obligatoires demandés** : `exercise_id`, `title`, `description`, `category`, `difficulty`, `target_muscles`, `equipment`, `media_type`, `storage_provider`, `storage_key`, `thumbnail_key`, `duration_seconds`, `resolution`, `codec`, `file_size`, `mime_type`, `sha256`, `rights_status`, `rights_evidence`, `production_approved`, `created_at`, `updated_at` — tous présents ci-dessus.

### 4.3 Statuts de droits (énumération stricte)

Valeurs autorisées exactement :

- `pending_verification`
- `permission_required`
- `authorized_for_download`
- `authorized_for_hosting`
- `authorized_for_reuse`
- `rejected`
- `metadata_only`

### 4.4 Règles de validation strictes

1. **Champs requis** : tous les champs obligatoires doivent être présents, non nuls et non vides (`description` peut être une chaîne vide seulement si explicitement autorisé par le schéma, sinon non vide).
2. **Enums** : `media_type` ∈ `{video, thumbnail_only?}` — pour le pipeline vidéo, `video` ; `storage_provider` = `backblaze_b2` ; `rights_status` ∈ liste ci-dessus ; `streaming_type` ∈ `{progressive_range, hls}` (HLS non activé au démarrage).
3. **Types** : `duration_seconds` > 0 et borné (ex. ≤ 3600) ; `file_size` entier > 0 et ≤ limite configurée ; `resolution` au format `^\d{3,4}x\d{3,4}$` ; `codec` non vide (ex. `h264/aac`) ; `sha256` hexadécimal de 64 caractères ; `mime_type` ∈ liste blanche (`video/mp4` au départ).
4. **Clés de stockage** : `storage_key` et `thumbnail_key` doivent correspondre au motif serveur `^media/exercises/[a-z0-9_-]+/[a-z0-9_-]+/v[1-9][0-9]*/(video-(480p|720p)\.mp4|thumbnail\.webp)$` ; interdiction de `..`, slash initial, backslash, URL, espace, caractère de contrôle.
5. **Cohérence** : chaque variante doit avoir `storage_key`, `resolution`, `file_size`, `sha256`, `mime_type` ; `sha256` du document doit correspondre à la variante principale ; `thumbnail_key` doit exister dans le même dossier versionné.
6. **Droits** : `rights_evidence` doit être un objet non vide avec `rights_holder`, `evidence_ref`, `authorized_uses` (liste non vide), `authorization_date`, `verification_date`. Si `rights_status` ∈ `{authorized_for_download, authorized_for_hosting, authorized_for_reuse}`, la preuve doit être présente et non expirée (`expiration_date` absente ou > maintenant).
7. **Gate de lecture production** : une vidéo n'est lisible que si **toutes** les conditions suivantes sont vraies :
   - `rights_status == "authorized_for_reuse"` ;
   - `production_approved == true` ;
   - `rights_evidence` valide et non expirée ;
   - `rights_evidence.authorized_uses` contient au minimum hosting/streaming/reuse (selon nomenclature retenue) ;
   - l'objet de stockage existe et sa taille/checksum sont cohérents (vérification à l'upload puis contrôle de head/cache).
   - `authorized_for_download` ou `authorized_for_hosting` **ne suffisent pas** à la lecture applicative.
   - `metadata_only` n'est jamais exposé comme média lisible.
8. **`production_approved`** : booléen, valeur par défaut `false` ; ne peut être passé à `true` que par une action admin explicite après validation des droits ; jamais modifiable par un client.
9. **Métadonnées variables** : `category`, `title`, `description`, `difficulty`, `target_muscles`, `equipment` peuvent être mis à jour sans changer les clés de stockage (d'où l'absence de `category` dans la clé).
10. **Pas d'URL signée stockée** : aucune URL temporaire dans MongoDB ; les clés sont stockées, les URLs sont générées à la demande.
11. **Pas de binaire** : aucun champ binaire, base64 ou fichier dans MongoDB.
12. **Horodatage** : `created_at`/`updated_at` en UTC ISO 8601 ; `updated_at >= created_at`.

### 4.5 Index proposés (à créer seulement après approbation)

- `{ media_id: 1 }` unique
- `{ exercise_id: 1, asset_id: 1, version: 1 }` unique
- `{ exercise_id: 1, production_approved: 1, rights_status: 1 }`
- `{ category: 1, difficulty: 1 }`
- `{ updated_at: -1 }` pour le manifeste de cache

---

## 5. Endpoints FastAPI (résumé ; spécification complète dans le document dédié)

| Méthode | Endpoint | Auth | Rôle |
|---|---|---|---|
| `GET` | `/api/media/exercises` | `require_user` | Liste paginée des médias approuvés et autorisés, sans clés de stockage |
| `GET` | `/api/media/exercises/{id}` | `require_user` | Métadonnées publiques d'un média approuvé |
| `GET` | `/api/media/exercises/{id}/playback` | `require_user` | Vérifie droits + quotas, choisit la variante, retourne URL signée opaque courte + expiration |
| `GET` | `/api/media/exercises/{id}/thumbnail` | `require_user` | Sert la vignette depuis B2 via passerelle (ou URL opaque courte) |
| `GET` | `/api/media/cache/manifest` | `require_user` | Manifeste versionné pour invalidation/préchargement du cache Flutter |
| `GET` | `/api/media/stream/{token}` | Jeton signé opaque + validation serveur | Passerelle Range vers B2 ; cible des URLs de lecture |

Détail des paramètres, réponses, erreurs et contraintes : voir `SPORT_ENERGY_FASTAPI_MEDIA_API_SPEC.md`.

---

## 6. Stratégie de streaming

| Critère | 1. MP4 progressif + HTTP Range | 2. HLS (une qualité) | 3. HLS adaptatif (ABR 480p/720p+) |
|---|---|---|---|
| Compatibilité Infinix HOT 20 | **Excellente** : `video_player` Android lit MP4 H.264/AAC et gère Range/seek | Bonne (ExoPlayer), mais complexité de playlists/segments | Bonne mais dépend d'un lecteur HLS et de variantes |
| Consommation réseau | Faible : 1 GET initial + quelques Range ; pas de segments inutilisés | Segments téléchargés même si l'utilisateur quitte tôt | Meilleure adaptation mais surcoût de manifeste + segments |
| Latence | Faible avec `moov` en début de fichier (`faststart`) | Latence de playlist + premiers segments | Latence supplémentaire (manifeste + choix de variante) |
| Efficacité du cache | **Élevée** : fichier unique versionné, cache LRU simple, reprise par octets | Moyenne : dizaines de fichiers/segments à indexer | Complexe : variantes et segments multiples |
| Transactions B2 | Faible : ~1–4 Class B par vue | Élevée : 1 playlist + plusieurs segments par vue (Class B) | Très élevée : playlists + segments par variante |
| Coût stockage B2 | Faible : 1 ou 2 MP4 par exercice | Moyen : segments + playlist | Élevé : plusieurs variantes + segments |
| Complexité d'implémentation | **Faible** : `GetObject` + `Range` + `Content-Range` | Moyenne : génération ffmpeg, signature de chaque playlist/segment | Élevée : transcodage multi-débits, manifestes maîtres, lecture adaptative |
| Décision | **Recommandé pour la première implémentation** | Non prioritaire | Conditionnel, après mesures terrain |

**Recommandation :**

1. **Phase 1** : MP4 progressif `faststart` H.264/AAC, variantes 480p et 720p si le transcodage est validé, servies via la passerelle FastAPI + requêtes `Range` uniques.
2. **Qualité par défaut** : `auto` → 480p sur données mobiles, 720p sur Wi-Fi (paramétrable) ; l'utilisateur peut choisir.
3. **HLS/ABR** uniquement si les mesures Infinix HOT 20 montrent un rebuffering significatif et après validation des droits, du surcoût stockage/egress et des plafonds. Les GET HLS sont des opérations **Class B**, pas Class D.
4. La passerelle doit gérer `Range: bytes=start-end` (plage unique), renvoyer `206 Partial Content`, `Content-Range`, `Content-Length`, `Accept-Ranges: bytes`, et `416` si plage invalide. Ne pas mettre le fichier entier en mémoire.

---

## 7. Cache Flutter — résumé

Voir `SPORT_ENERGY_FLUTTER_CACHE_DESIGN.md` pour le détail. Principes :

- Cache média principal **500 Mo**, nettoyage déclenché à **80 % (400 Mo)**, éviction jusqu'à **70 % (350 Mo)** par LRU ; cache vignettes séparé (50 Mo).
- Entrées **versionnées** (`mediaId + version + qualité`), index atomique dédié, vérification d'intégrité (`size` + `sha256`).
- Trois modes distincts : cache de streaming temporaire, téléchargement partiel reprenable, téléchargement complet hors-ligne épinglé.
- Prefetch **Wi-Fi uniquement, opt-in** ; aucun prefetch automatique sur données mobiles.
- Reprise après interruption et changement réseau, rafraîchissement unique d'URL expirée, indicateurs hors-ligne.
- **Aucune modification du lecteur actuel dans ce lot** ; extension additive future uniquement.

---

## 8. Contrôles de sécurité de l'architecture

| Menace | Contrôle |
|---|---|
| Fuite de clé B2 | Clés backend uniquement ; jamais Flutter/Git/logs/MongoDB/réponses ; redaction des logs |
| Accès non autorisé | JWT `require_user` ; gate `authorized_for_reuse` + `production_approved` ; bucket privé |
| Partage d'URL de lecture | Jeton opaque signé, TTL 300 s (max 600 s), `Cache-Control: no-store`, non journalisé, lié au média/variante/version |
| Énumération de médias non approuvés | Retour `404` générique pour les médias non approuvés/inexistants côté utilisateur ; pas de clés de stockage exposées |
| Injection de chemin | Clés générées serveur, motif strict, aucune entrée client dans les clés |
| Upload non autorisé | `MEDIA_UPLOAD_ENABLED=false` par défaut ; routes admin `require_roles` ; validation MIME/taille/checksum ; gate de droits |
| Coût involontaire | Plafonds B2, Event Notifications désactivées, budgets backend, cache client, pas de retry infini |
| Déni de service / rafales | Rate limiting FastAPI sur playback/stream/manifest, taille de plage limitée, timeout B2 |
| Compromission d'un média | Checksum SHA-256, versionnement, retrait/expiration de droits, invalidation du manifeste |

---

## 9. Analyse de coût et de capacité

### 9.1 Hypothèses explicites

- Unités **décimales** : 1 Go = 1 000 Mo = 1 000 000 000 octets.
- Durée moyenne d'un clip : **30 s**.
- **720p** : H.264/AAC ~**1 500 kbit/s** = 187,5 ko/s → **5,625 Mo** pour 30 s.
- **480p** : H.264/AAC ~**800 kbit/s** = 100 ko/s → **3,0 Mo** pour 30 s.
- Vignette WebP : ~**50 ko** ; métadonnée : ~5 ko (négligeable).
- Stockage : 10 Go gratuits ; au-delà facturation conservatrice ~0,00695 $/Go-mois (écart avec la note 0,005 $/Go-mois signalé).
- Egress gratuit : **3 × stockage moyen mensuel** (octets-heures sur le cycle) → 2 Go = 6 Go/mois ; 5 Go = 15 Go/mois ; 10 Go = 30 Go/mois.
- Les vues ci-dessous supposent **aucun cache client**, aucune vignette, aucun surcoût de reprise Range ; c'est un **pire cas froid**.
- Le plafond console actuel de **1 Go/jour de bande passante** (soit ~182 vues 720p ou ~341 vues 480p par jour sans cache) est plus restrictif que l'egress mensuel ; il devra être surveillé/ajusté après approbation.
- Aucun moyen de paiement n'est ajouté ; sans carte, les dépassements attendus sont des **blocages 403**, pas des prélèvements ; ce comportement sans carte n'est pas une garantie contractuelle officielle de coût 0 $.

### 9.2 Capacité de stockage

| Scénario de stockage | 480p seul (~3,0 Mo/clip) | 720p seul (~5,625 Mo/clip) | 480p + 720p par exercice (~8,625 Mo) |
|---:|---:|---:|---:|
| **2 Go** | ~660 clips (666 max théorique, marge vignettes ≈ 650) | ~350 clips (355 max, ≈ 350) | ~230 exercices |
| **5 Go** | ~1 650 clips (≈ 1 660) | ~880 clips (≈ 888) | ~575 exercices |
| **10 Go** | ~3 300 clips (≈ 3 333) | ~1 770 clips (≈ 1 777) | ~1 150 exercices |

> Les valeurs « clips » et « exercices » sont des ordres de grandeur ; chaque exercice peut avoir plusieurs assets/versions. Les vignettes et métadonnées ajoutent ~1–2 %.

### 9.3 Egress mensuel gratuit, vues et éventuel dépassement

| Stockage moyen mensuel | Egress gratuit/mois | Vues 720p 30 s (5,625 Mo) | Vues 480p 30 s (3,0 Mo) | Dépassement si 10 Go téléchargés | Dépassement si 30 Go téléchargés | Dépassement si 60 Go téléchargés |
|---:|---:|---:|---:|---:|---:|---:|
| **2 Go** | 6 Go | ~1 066 | ~2 000 | 4 Go × 0,01 = **0,04 $** | 24 Go × 0,01 = **0,24 $** | 54 Go × 0,01 = **0,54 $** |
| **5 Go** | 15 Go | ~2 666 | ~5 000 | 0 $ (dans le quota) | 15 Go × 0,01 = **0,15 $** | 45 Go × 0,01 = **0,45 $** |
| **10 Go** | 30 Go | ~5 333 | ~10 000 | 0 $ | 0 $ (dans le quota) | 30 Go × 0,01 = **0,30 $** |

**Lecture :** ces montants ne s'appliqueraient **que si un moyen de paiement était ajouté** et si les plafonds étaient dépassés ; ce n'est pas le cas cible. Sans carte, l'API B2 renvoie `403 download_cap_exceeded` / `transaction_cap_exceeded` à l'atteinte des plafonds. Les chiffres illustrent le risque résiduel et la nécessité de garder les plafonds bloquants.

**Stockage au-delà de 10 Go (si carte ajoutée plus tard) :** 12 Go pendant un mois ≈ 2 Go × 0,00695 ≈ **0,014 $** (ordre de grandeur ; sans carte, comportement à confirmer en console sans ajouter de carte).

### 9.4 Impact du cache Flutter

- Cache de **500 Mo** par appareil ≈ **88 clips 720p** (500 / 5,625) ou **166 clips 480p** (500 / 3,0).
- À 100 % de cache hit sur une relecture : 0 octet egress et 0 transaction B2 pour la lecture ; seuls les appels `/playback`/`manifest` consomment des requêtes API FastAPI (pas B2 si l'URL en cache est encore valide/version inchangée).
- À 50 % de cache hit global : l'egress et les transactions B2 sont divisés par ~2 ; les scénarios de vues doublent approximativement avant dépassement.
- Le cache réduit aussi la pression sur le plafond journalier de 1 Go de download affiché.

### 9.5 Impact sur les transactions B2

- **MP4 progressif** : ~1 GET initial + 1–3 requêtes Range par vue (seek/reprise) ≈ **2–4 Class B par vue** ; Class A uniquement lors des uploads admin ; Class C quasi nul (pas de listing en lecture) ; Class D = 0.
- À 10 000 vues/mois : ~20 000–40 000 Class B/mois ≈ **667–1 333/jour en moyenne**, sous la limite affichée de 2 500/jour, mais des pics de simultanéité peuvent la dépasser.
- **HLS** multiplierait les requêtes par ~5–10+ par vue (playlist + segments), ce qui reste Class B gratuit mais augmente le risque de plafond journalier et la complexité.
- Le manifeste de cache et les appels playback sont des requêtes FastAPI (pas des transactions B2) ; les métadonnées viennent de MongoDB.

### 9.6 Limites de l'analyse

- Débits, tailles et durées sont des hypothèses ; ils doivent être mesurés sur les vrais fichiers après validation des droits.
- La moyenne mensuelle de stockage dépend de la date des uploads (un upload en milieu de mois réduit le quota egress gratuit du cycle).
- Les plafonds B2 par jour et l'egress mensuel sont deux mécanismes distincts ; les deux peuvent bloquer la lecture.
- Les coûts backend/PC de test (électricité, connexion) ne sont pas inclus dans B2.

---

## 10. Gate de droits Pinterest et wger

### 10.1 Situation actuelle (inchangée)

- **406 Pins Pinterest** uniques inventoriés ; **0** autorisation vérifiée.
- **279** candidats vidéo (`permission_required`) ; **127** cartes sans durée (`pending_verification`) ; tous en conservation `metadata_only`.
- **120 clips wger locaux** : licence CC-BY-SA 4.0 documentée mais **0 éligible au pipeline cloud de production** tant que les droits à l'image/publicité et les obligations ShareAlike des dérivés HLS ne sont pas validés juridiquement.
- **Aucune migration automatique** ; aucun téléchargement/upload Pinterest.

### 10.2 Champs à conserver par Pin

Pour chaque Pin, conserver : `pin_id`, `pin_url`, `title`, `creator`, `original_source`, `media_type`, `duration`, `thumbnail_reference`, `rights_status`, `permission_evidence`, `permission_scope`, `verification_date`.

### 10.3 Six niveaux de permission à distinguer

Un Pin sauvegardé ou publiquement accessible **n'est la preuve d'aucune** de ces permissions :

| Permission | Signification | Preuve minimale |
|---|---|---|
| 1. **View** | Consulter sur la plateforme d'origine | Accès public au Pin (ne suffit pas pour télécharger) |
| 2. **Download** | Télécharger une copie | Autorisation écrite explicite couvrant le téléchargement |
| 3. **Store** | Stocker dans un bucket privé | Autorisation couvrant le stockage, y compris cloud privé |
| 4. **Host** | Héberger et diffuser depuis Sport Energy | Autorisation couvrant l'hébergement et la diffusion (signed URLs privées) |
| 5. **Redistribute** | Redistribuer dans l'application / dérivés | Autorisation couvrant la distribution, le transcodage/les dérivés si nécessaire |
| 6. **Commercial** | Usage commercial | Clause commerciale explicite ; sinon usage non commercial à confirmer |

### 10.4 Workflow de vérification (aucune exécution dans ce lot)

1. **Inventaire** : partir uniquement des 406 Pins existants ; ne pas recollecter Pinterest.
2. **Qualification** : documenter le titulaire des droits (créateur/marque) à partir des métadonnées et des mentions visibles ; ne pas présumer.
3. **Contact** : contacter le créateur/ayant droit via un canal public ou direct ; modèle de demande précisant : usages demandés (download/store/host/redistribute/commercial), durée, territoire, mention d'attribution, droit de retrait.
4. **Preuve écrite** : archiver la réponse (référence de document/e-mail, date, portée, expiration) hors bucket public ; ne pas stocker de données personnelles inutiles.
5. **Décision** : mettre à jour `rights_status` uniquement selon la portée réellement accordée ; en cas de refus ou d'absence de réponse, passer à `rejected` ou laisser `permission_required`.
6. **Gate d'upload** : aucun téléchargement avant `authorized_for_download` ; aucun upload avant `authorized_for_hosting` ; aucune lecture production avant `authorized_for_reuse` + `production_approved=true`.
7. **Retrait** : si l'autorisation expire ou est retirée, désactiver la lecture, invalider le manifeste/cache et supprimer l'objet selon procédure approuvée.
8. **Cas wger** : traiter séparément les droits à l'image et la compatibilité ShareAlike avec les dérivés (HLS/MP4) ; ne pas uploader les 120 clips tant que la décision juridique n'est pas documentée.

---

## 11. Risques résiduels

| Risque | Niveau | Parade |
|---|---|---|
| Droits non obtenus → catalogue vide | Élevé | Gate strict ; aucune exception ; communication utilisateur sur le contenu indisponible |
| Plafond journalier 1 Go / 2 500 Class B atteint | Moyen | Cache Flutter, lecture progressive, message d'erreur clair, surveillance, pas de retry infini ; ajustement de plafond après approbation |
| Egress au-delà de 3× stockage moyen | Moyen | Cache 500 Mo, pas de prefetch mobile, variantes 480p, limites backend, pas de carte |
| B2 indisponible / 503 | Moyen | Backoff exponentiel borné, lecture cache local si disponible, message honnête, pas de boucle |
| Fuite d'URL signée | Faible/Moyen | TTL 300 s, `Cache-Control: no-store`, jeton opaque sans clé B2, non journalisé |
| Compromission clé admin | Faible | Clé séparée, bucket+préfixe restreints, rotation/révocation, `MEDIA_UPLOAD_ENABLED=false` |
| Cache corrompu / stockage téléphone | Faible | Index atomique, vérification SHA-256, LRU 500 Mo, nettoyage 80 % → 70 % |
| Dérive entre MongoDB et B2 | Moyen | Vérification head/checksum à l'upload, réconciliation admin, pas de suppression automatique |
| Absence de garantie 0 $ | Moyen | Plafonds, absence de carte, Event Notifications off, surveillance mensuelle |
| Complexité de la passerelle Range | Moyen | Tests dédiés, streaming par blocs sans buffer complet, timeouts/limites, repli documenté |

---

## 12. Conclusion

**LOT 3: DESIGN COMPLETE / IMPLEMENTATION NOT STARTED**
**MEDIA MIGRATION: BLOCKED UNTIL RIGHTS VERIFIED**

L'architecture cible est définie : Flutter authentifié → FastAPI (droits, URLs signées opaques, passerelle Range, quotas) → B2 privé, MongoDB métadonnées uniquement. La structure de clés est versionnée et sans catégorie mutable ; le schéma `exercise_media` impose un gate strict ; le streaming recommandé est MP4 progressif + Range avec HLS conditionnel ; le cache Flutter est LRU 500 Mo / 80 % → 70 % avec cache vignettes séparé. Aucune implémentation n'a démarré.
