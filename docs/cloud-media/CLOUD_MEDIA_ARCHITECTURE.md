# Architecture médiathèque cloud — proposition (LOT 2 / préparation LOT 3)

- Date : 24/12/2026
- Statut : **document de conception proposé, non implémenté, en attente d'approbation explicite.**
- Aucun code Flutter/FastAPI/Express, aucune configuration, aucun compte cloud, aucun bucket, aucun upload et aucune écriture MongoDB n'ont été réalisés.
- Documents liés : `LOT_0_PROJECT_AUDIT.md`, `MEDIA_RIGHTS_VERIFICATION_REPORT.md`, `AUTHORIZED_MEDIA_CATALOG.json`, `CLOUD_STORAGE_PROVIDER_COMPARISON.md`.

---

## 1. Principes et contraintes

1. **Gate de droits obligatoire** : seuls les médias avec preuve documentée couvrant téléchargement, hébergement, traitement et réutilisation (y compris usage commercial si applicable) peuvent entrer dans le pipeline de production. Les 406 Pins Pinterest restent en métadonnées uniquement; les 120 clips wger locaux restent hors production tant que les droits à l'image et les obligations ShareAlike ne sont pas validés.
2. **MongoDB = métadonnées et références**; le stockage objet contient les fichiers médias. Aucun binaire vidéo dans MongoDB.
3. **Pas de bibliothèque vidéo dans l'APK** : streaming sécurisé depuis le cloud.
4. **Bucket privé par défaut**, URLs signées courtes, aucun credential dans Flutter, Git, logs ou réponses publiques.
5. **Aucune régression** : les contrats API existants, l'authentification, la navigation, l'UI, le système CV et la visionneuse 3D sont préservés.
6. **Work incrémental et vérifiable** : sauvegarde avant migration, aucune écriture production sans approbation, aucun résultat inventé.

---

## 2. Architecture logique cible

```text
Sources Pinterest (406 références, métadonnées seules)
        |
        v
Découverte média & extraction de métadonnées (heuristiques + validation manuelle)
        |
        v
Vérification des droits (gate: statuts, preuves, validation juridique)
        |
        v  (uniquement médias authorized_for_reuse)
Pipeline de traitement autorisé (probe, checksum, doublons, thumbnail, HLS, upload idempotent)
        |
        v
Stockage objet privé Cloudflare R2 (bucket sport-energy-media)
        |
        +---- FastAPI (auth, contrôle de publication, génération d'URLs signées / playback)
        |
        +---- MongoDB Atlas (exercises: métadonnées, media, source, rights)
        |
        v
Application Flutter Sport Energy
  - catalogue / catégories / détails / groupes musculaires / équipement
  - lecteur HLS adaptatif + cache segmentaire intelligent + états de chargement/erreur/retry
  - CV et visionneuse 3D conservés séparément
```

Flux de lecture :

```text
Flutter -> FastAPI /playback (JWT utilisateur, exercice/mediaId)
FastAPI -> vérifie droits + statut de publication + disponibilité
FastAPI -> génère autorisation de lecture courte durée (playlist HLS + segments signés)
Flutter -> lit HLS via HTTPS; met en cache les segments autorisés; rafraîchit l'autorisation si expirée
```

---

## 3. Composants

### 3.1 Gate de droits et catalogue

- Statuts autorisés : `pending_verification`, `permission_required`, `authorized_for_download`, `authorized_for_hosting`, `authorized_for_reuse`, `rejected`, `metadata_only`.
- Un média n'entre dans le pipeline de production que si :
  - `rightsStatus == authorized_for_reuse` (ou statuts progressifs complets selon le workflow retenu, avec `authorizedUses` couvrant téléchargement, hébergement, traitement et réutilisation);
  - `authorizationEvidence` est présente et vérifiable;
  - `authorizedUses` inclut les usages nécessaires (dont usage commercial si Sport Energy est commercial);
  - aucune expiration non valide.
- Sinon : conserver uniquement les métadonnées permises et l'URL originale; ne jamais télécharger ni uploader.
- Preuves de droits stockées dans un espace privé/contrôlé; dans MongoDB, stocker une référence, pas des documents sensibles en clair dans des champs publics.
- Aucun droit inventé : les mentions de créateur dans un titre Pinterest ne constituent pas une preuve.

### 3.2 Pipeline de traitement (à implémenter après approbation)

Pour chaque vidéo autorisée :

1. Valider l'enregistrement d'autorisation (gate) avant toute opération fichier.
2. Récupérer le fichier original autorisé (source fournie par le titulaire, licence documentée ou dépôt interne).
3. Vérifier l'intégrité du fichier (taille, type réel, lecture complète contrôlée).
4. Détecter le format (conteneur, codecs) avec `ffprobe`.
5. Extraire durée, résolution, débit, présence audio/vidéo.
6. Valider les flux audio/vidéo (au moins un flux vidéo valide, durée > 0, résolution exploitable).
7. Calculer le SHA-256 et détecter les doublons avant upload (index par checksum). Le doublon wger connu `475_244.mp4` / `477_243.mp4` devra être arbitré sans suppression non validée.
8. Générer une vignette (JPEG/WebP) à partir d'une image représentative.
9. Optionnellement transcoder vers des formats mobiles et générer HLS adaptatif (voir section 4).
10. Uploader de façon idempotente vers R2 (clé stable, écriture conditionnelle/temporaire; pas de double upload).
11. Enregistrer/mettre à jour les métadonnées MongoDB (mediaId, storageKey, checksum, statuts).
12. Vérifier l'accessibilité via le mécanisme de livraison autorisé (URL signée temporaire de contrôle) sans rendre l'objet public.
13. Marquer `processingStatus = ready`, ou `failed` avec diagnostic sans secrets.

États de job proposés : `queued`, `validating_rights`, `fetching`, `probing`, `transcoding`, `uploading`, `verifying`, `ready`, `failed`, `rejected`.

Robustesse :

- clé d'idempotence par `(exerciseId, checksum, mediaVersion)`;
- reprise des jobs interrompus, retries avec backoff sur erreurs réseau/transitoires;
- fichiers temporaires dans un répertoire dédié, nettoyés après succès/échec;
- limites de taille, validation MIME/conteneur, pas d'upload si gate non satisfait;
- journalisation sans credentials ni URLs signées complètes;
- conservation de la source et des mentions d'attribution.

### 3.3 Organisation du stockage objet (R2 privé)

Structure logique stable :

```text
sport-energy-media/
    exercises/
        chest/
        back/
        shoulders/
        biceps/
        triceps/
        legs/
        glutes/
        abs/
        full_body/
    thumbnails/
        exercises/
    3d-assets/
        characters/
        anatomy/
        animations/
```

Exemple de clés stables :

```text
exercises/chest/<exerciseId>/<mediaId>/v<mediaVersion>/original.mp4
exercises/chest/<exerciseId>/<mediaId>/v<mediaVersion>/hls/master.m3u8
exercises/chest/<exerciseId>/<mediaId>/v<mediaVersion>/hls/480p/index.m3u8
exercises/chest/<exerciseId>/<mediaId>/v<mediaVersion>/hls/480p/seg_00001.ts
exercises/chest/<exerciseId>/<mediaId>/v<mediaVersion>/hls/720p/index.m3u8
exercises/chest/<exerciseId>/<mediaId>/v<mediaVersion>/hls/720p/seg_00001.ts
thumbnails/exercises/<exerciseId>/<mediaId>/v<mediaVersion>.jpg
```

- Catégories initiales à valider : `chest`, `back`, `shoulders`, `biceps`, `triceps`, `legs`, `glutes`, `abs`, `full_body`.
- Un objet n'est jamais écrasé sans nouvelle `mediaVersion`; l'ancienne version peut être conservée jusqu'à purge validée.
- Les originaux et les dérivés HLS sont séparés; les vignettes sont indexées par `thumbnailKey`.
- Aucun bucket public, aucune liste publique d'objets.

### 3.4 Livraison sécurisée (playlists et segments)

- Le backend FastAPI authentifie l'utilisateur, vérifie `processingStatus`, `rightsStatus` et la publication avant toute génération d'URL.
- Livraison via **URLs présignées de courte durée** vers R2 (expiration configurable, par exemple 300–900 secondes).
- Pour HLS, les URIs relatives des segments ne conservent pas automatiquement les paramètres de requête de la playlist maître. Deux approches à choisir en LOT 3 :
  1. **Playlists servies par FastAPI** : le backend génère/renvoie les playlists HLS avec des URLs présignées courtes par variante et par segment; les segments sont ensuite lus directement depuis R2. Simple, compatible avec un petit catalogue et des vidéos courtes.
  2. **Validation par jeton court devant le stockage** (par exemple Worker/CDN) : un jeton de lecture court est vérifié pour chaque playlist/segment; moins de réécriture mais ajoute une brique d'infrastructure.
- Dans les deux cas : expiration courte, renouvellement via `/playback`, aucune URL publique permanente, aucun secret de stockage dans l'application.
- En cas de 401/403/410 sur un segment ou une playlist : le client demande une nouvelle autorisation de lecture; ne jamais réutiliser indéfiniment une URL expirée.

---

## 4. HLS adaptatif et cache Flutter (exigences A, B, C)

### 4.1 A — Streaming HLS adaptatif

- Générer, pour chaque média autorisé, un **master playlist HLS** et des variantes adaptatives :
  - **480p** : H.264 + AAC, segments de 4 à 6 s (profil mobile/économique);
  - **720p** : H.264 + AAC, segments de 4 à 6 s (profil supérieur);
  - qualité supplémentaire éventuelle si la source est adaptée (par exemple 360p pour source verticale/basse résolution); ne pas gonfler inutilement les dérivés.
- Conserver l'original autorisé à côté des dérivés HLS; ne pas transcoder à la volée à chaque requête.
- Sélection de la qualité par le lecteur selon le réseau et l'appareil (ABR); ne pas télécharger tout le master/catalogue inutilement.
- Compatibilité à vérifier avant implémentation : `video_player` (ExoPlayer/Media3 côté Android) lit HLS via URL réseau sous réserve de validation sur Infinix HOT 20; aucune conclusion de performance n'est affirmée avant test réel.
- Toute lecture passe par une autorisation serveur; aucun segment non autorisé n'est servi.

### 4.2 B — Cache vidéo intelligent Flutter

**Constat d'audit** : `video_player` 2.14.1 ne fournit pas nativement une API de cache segmentaire HLS. Il faut donc valider une solution réelle avant de coder, par exemple :

- proxy HTTP local boucle locale (Dart/Android) qui intercepte les requêtes de segments, sert les segments en cache et télécharge les manquants avec l'autorisation en cours;
- ou lecteur Android/ExoPlayer/Media3 avec `CacheDataSource` exposé via plugin/canal de plateforme;
- ou une bibliothèque Flutter compatible HLS + cache, après vérification de licence, maintenance et compatibilité Android/Infinix HOT 20.

**Ne pas supposer** qu'un simple cache de fichiers ou le cache par défaut d'ExoPlayer satisfait l'exigence de cache segmentaire contrôlé. Un prototype de compatibilité est requis avant toute intégration.

Spécification fonctionnelle proposée :

- Clé de cache : `mediaId + mediaVersion + qualité + index/nom de segment`.
- Stockage disque des segments accédés; index de cache (taille, dernière utilisation, version du média, checksum/ETag éventuel).
- Réutilisation des segments valides; invalidation automatique si `mediaVersion` change ou si le média est retiré/expiré.
- **LRU** : limite configurable, valeur par défaut **500 Mo**; déclenchement du nettoyage à **80 %** de la limite (par exemple ramener sous 70 %, ou supprimer jusqu'à repasser sous le seuil); ne pas évincer les segments en cours de lecture.
- Préchargement **Wi-Fi uniquement et optionnel**; **aucun préchargement automatique en données mobiles** sans activation explicite de l'utilisateur.
- URLs signées expirées : ne pas les conserver comme cache valide au-delà de leur expiration; en cas de 401/403/410, demander une nouvelle autorisation `/playback` et réessayer une fois; journaliser sans jeton.
- Libération des contrôleurs, arrêt des tâches de préchargement, fermeture du proxy local et libération des références de cache lors de la sortie de l'écran ou de l'arrêt de la lecture.
- Les réglages (limite de cache, Wi-Fi-only, préchargement) sont **configurables** (paramètres application et/ou configuration distante), jamais codés en dur.

### 4.3 C — Hors-ligne et performance mobile

- **Hors-ligne partiel** : les segments déjà en cache peuvent être relus hors connexion; l'application indique clairement les parties disponibles et les limites. Les segments manquants nécessitent le réseau.
- **Téléchargement complet temporaire d'une vidéo** : fonctionnalité distincte, optionnelle et soumise à une autorisation/implémentation dédiée; ne pas la confondre avec le cache segmentaire. Aucune implémentation n'est incluse dans ce lot.
- Protocole de test à exécuter sur l'Infinix HOT 20 (et un appareil bas de gamme si possible) :
  - latence du premier affichage / démarrage de lecture;
  - nombre et durée des rebuffers;
  - mémoire utilisée et stabilité;
  - volume réseau consommé (Wi-Fi vs données mobiles);
  - taux de réussite des requêtes de segments;
  - taux de succès du cache et taille de cache après usage;
  - comportement après coupure réseau puis reconnexion (reprise, rafraîchissement d'autorisation, lecture des segments en cache);
  - comportement lors d'un changement de qualité 480p/720p.
- Le catalogue média ne doit pas être chargé entièrement en mémoire; utiliser pagination, lazy loading et chargement à la demande.

---

## 5. Modèle MongoDB proposé (additif, sans écriture dans ce lot)

Objectif : ne pas dupliquer les exercices existants et ne pas casser les champs actuels (`id`, `name`, `name_fr`, `category`, `video`, etc.). Ajouter des champs structurés uniquement aux exercices disposant de médias vérifiés.

Exemple de document `exercises` enrichi :

```json
{
  "id": "ex_hammer_curls",
  "name": "Hammer Curls",
  "name_fr": "Curl marteau",
  "category": "arms",
  "primaryMuscles": ["biceps", "brachialis"],
  "secondaryMuscles": ["forearm"],
  "equipment": ["dumbbell"],
  "difficulty": "debutant",
  "instructions": ["..."],
  "media": {
    "items": [
      {
        "mediaId": "med_<uuid>",
        "type": "video",
        "storageProvider": "cloudflare_r2",
        "bucket": "sport-energy-media",
        "storageKey": "exercises/biceps/ex_hammer_curls/med_<uuid>/v1/original.mp4",
        "mediaVersion": 1,
        "mimeType": "video/mp4",
        "fileSize": 0,
        "duration": 0,
        "width": 0,
        "height": 0,
        "thumbnailKey": "thumbnails/exercises/ex_hammer_curls/med_<uuid>/v1.jpg",
        "checksum": "sha256:<hex>",
        "processingStatus": "ready",
        "hls": {
          "masterKey": "exercises/biceps/ex_hammer_curls/med_<uuid>/v1/hls/master.m3u8",
          "segmentDurationSeconds": 4,
          "renditions": [
            {"quality": "480p", "width": 854, "height": 480, "playlistKey": "exercises/biceps/ex_hammer_curls/med_<uuid>/v1/hls/480p/index.m3u8"},
            {"quality": "720p", "width": 1280, "height": 720, "playlistKey": "exercises/biceps/ex_hammer_curls/med_<uuid>/v1/hls/720p/index.m3u8"}
          ]
        }
      }
    ]
  },
  "source": {
    "platform": "wger",
    "originalPinId": null,
    "originalUrl": "https://wger.de/...",
    "creator": "Goulart",
    "attribution": "...",
    "originalPublicationDate": null
  },
  "rights": {
    "rightsStatus": "pending_verification",
    "rightsHolder": "à confirmer",
    "authorizationEvidence": "référence privée contrôlée (pas de document sensible en clair)",
    "authorizedUses": [],
    "authorizationDate": null,
    "expirationDate": null
  },
  "createdAt": "...",
  "updatedAt": "..."
}
```

Notes :

- Les valeurs numériques ci-dessus sont des gabarits volontairement à zéro : **aucune donnée inventée** n'est écrite dans MongoDB.
- `rightsStatus` doit appartenir à la liste officielle; seul `authorized_for_reuse` (avec preuves et usages complets) rend un média publiable.
- Index proposés (à créer uniquement après approbation et sauvegarde) : index unique sparse sur `media.items.mediaId`, index sur `media.items.checksum`, index sur `media.items.processingStatus`, index sur `rights.rightsStatus`; conserver tous les index existants (`name_1`, `name_fr_1`, `category_1`, `equipment_1`, `difficulty_1`).
- Les collections existantes `exercises` et `videos` restent lisibles par l'application actuelle; aucune suppression ni réécriture n'est incluse dans ce lot.
- Les preuves d'autorisation détaillées et secrets restent hors champs publics.

---

## 6. API FastAPI proposée (après approbation uniquement)

### 6.1 Contrainte de compatibilité

Les routes existantes `GET /api/exercises`, `GET /api/exercises/{exercise_id}`, `GET /api/videos`, `GET /api/feature-content` sont publiques et utilisées par l'existant. **Ne pas modifier leurs contrats ni imposer une authentification cassante sans plan de migration validé.**

Option recommandée : ajouter une API média versionnée et additive, par exemple sous `/api/v2/exercises...` ou `/api/media/...`. Si les chemins exacts du cahier des charges sont exigés, les ajouter après les routes existantes en respectant l'ordre des routes FastAPI, et documenter la coexistence :

| Endpoint cible (cahier des charges) | Proposition compatible |
|---|---|
| `GET /api/exercises` | Existant public conservé; nouvelle liste média paginée sous `/api/v2/exercises` (ou `/api/media/exercises`) |
| `GET /api/exercises/{exercise_id}` | Existant public conservé; version média enrichie sous `/api/v2/exercises/{id}` |
| `GET /api/exercises/categories` | Ajout authentifié possible, à déclarer **avant** `/api/exercises/{exercise_id}` pour éviter la capture de « categories » comme identifiant |
| `GET /api/exercises/{exercise_id}/media` | Ajout authentifié sous `/api/v2/...` ou chemin équivalent |
| `GET /api/exercises/{exercise_id}/playback` | Ajout authentifié; ne renvoie que des URLs signées courtes et jamais de credentials |

### 6.2 Exigences pour tous les endpoints média

- Authentification JWT obligatoire (`require_user`); autorisation vérifiée selon le rôle/athlète.
- Pagination (`limit` raisonnable, par exemple 20 par défaut, maximum 100; `offset`) et filtres (`category`, `equipment`, `difficulty`, `muscle`, `q`).
- Ne jamais exposer les clés de stockage brutes, secrets, preuves privées ou médias non approuvés.
- Vérifier `rightsStatus == authorized_for_reuse`, `processingStatus == ready` et l'état de publication avant `media`/`playback`.
- Gérer proprement les médias indisponibles : 404/410/503 avec message clair, sans fuite d'information sensible.
- Rate limiting par utilisateur/IP sur les endpoints de lecture et de génération d'URLs.
- Journalisation sans jeton ni URL signée complète; en-têtes de cache appropriés; CORS déjà contrôlé par la configuration FastAPI.

---

## 7. Intégration Flutter proposée

- Conserver la navigation, l'authentification, le thème, les pages existantes et le système CV.
- Ajouter dans un lot ultérieur :
  - liste des catégories depuis l'API média;
  - liste paginée des exercices avec vignettes et états chargement/erreur/retry;
  - fiche exercice enrichie : groupes musculaires, équipement, variantes, démonstration vidéo;
  - lecteur HLS adaptatif avec cache segmentaire réel (section 4);
  - gestion des erreurs réseau, des URLs expirées et de l'indisponibilité d'un média;
  - libération systématique des contrôleurs et des ressources de cache.
- **Conserver** `VideoPlayerWidget` comme point d'intégration ou l'étendre de façon rétrocompatible; ne pas casser les écrans actuels qui utilisent `ExerciseCatalogRepository`.
- Le fallback hérité `ExerciseDataService` (images Unsplash/licence à vérifier) devra être traité dans un lot séparé après décision; ne pas l'utiliser comme source de médias cloud approuvés.
- **3D / CV** : la visionneuse GLB et l'analyse de pose restent séparées. Une vidéo autorisée peut servir de référence d'analyse de mouvement plus tard; elle ne devient jamais automatiquement une animation 3D. Aucune intégration CV/3D n'est modifiée dans ce lot.

---

## 8. Sécurité et performance

- Bucket R2 privé, URLs signées courtes, clés backend en variables d'environnement uniquement.
- Validation upload : taille max, type MIME/conteneur, flux, checksum, détection de doublons.
- Aucun upload de média non autorisé; le pipeline refuse avant écriture.
- Rate limiting sur les endpoints média; pagination/lazy loading; pas de chargement de toute la médiathèque en mémoire.
- CDN/egress : R2 sans frais de sortie; envisager un cache/CDN devant les segments si l'audience augmente, sans exposer le bucket.
- Logs sans secrets ni URLs signées complètes; conservation des preuves de droits dans un espace privé.
- Test de performance dédié sur Infinix HOT 20 avant toute affirmation de qualité de service.
- Sauvegarde MongoDB et des fichiers avant migration; rollback documenté; Express conservé jusqu'à validation explicite de coupure.

---

## 9. Plan d'implémentation proposé (LOT 3 — à approuver)

1. **Décisions préalables** : valider R2, la politique d'auth/versionnement API, le traitement des 120 clips wger, le plan HLS/cache.
2. **Provisionnement contrôlé** (après accord uniquement) : compte/bucket privé, clés backend, variables d'environnement, CORS; aucun secret dans Git/Flutter.
3. **Sauvegarde et gel** : sauvegarde MongoDB vérifiée; inventaire des fichiers; pas d'écriture production non contrôlée.
4. **Backend média** : module de stockage S3/R2, modèle de métadonnées additif, gate de droits, pipeline de traitement (probe, SHA-256, doublons, vignette, transcodage HLS), API média versionnée + `/playback`, rate limiting, tests.
5. **Import** : uniquement les médias ayant franchi le gate; commencer par un petit échantillon autorisé; vérifier accessibilité par URL signée; synchroniser MongoDB; ne jamais uploader les 406 Pins non autorisés.
6. **Flutter** : API média paginée, lecteur HLS, prototype de cache segmentaire réel, gestion expiration/erreur, réglages configurables, tests sur Infinix HOT 20.
7. **Validation** : tests d'autorisation, tests de non-régression API/Flutter/CV, tests HLS/cache/perf, rapport final `MEDIA_MIGRATION_REPORT.md` avec données réellement vérifiées.
8. **Gouvernance** : ne pas couper Express sans validation; ne pas modifier la production sans accord; mettre à jour la documentation à chaque étape.

### 9.1 Documents requis par le cahier des charges — statut

| Document requis | Statut au 24/12/2026 |
|---|---|
| `CLOUD_MEDIA_ARCHITECTURE.md` | **Créé** (présent document, proposition non implémentée) |
| `CLOUD_STORAGE_PROVIDER_COMPARISON.md` | **Créé** (LOT 2, recommandation R2) |
| `MEDIA_RIGHTS_VERIFICATION_REPORT.md` | **Créé** (LOT 1, 0 média autorisé) |
| `AUTHORIZED_MEDIA_CATALOG.json` | **Créé** (406 références Pinterest metadata-only, 120 clips wger en attente, `authorizedMedia: []`) |
| `MEDIA_PROCESSING_PIPELINE.md` | À produire en LOT 3 (spécification détaillée du pipeline) |
| `MONGODB_EXERCISE_MEDIA_SCHEMA.md` | À produire en LOT 3 (schéma/index/migration détaillés) |
| `FASTAPI_MEDIA_API_SPEC.md` | À produire en LOT 3 (OpenAPI/contrats détaillés) |
| `FLUTTER_MEDIA_INTEGRATION_PLAN.md` | À produire en LOT 3 (plan détaillé HLS/cache/UI) |
| `MEDIA_SECURITY_AUDIT.md` | À produire après implémentation (audit réel) |
| `MEDIA_MIGRATION_REPORT.md` | À produire après migration réelle (aucune migration effectuée à ce jour) |

---

## 10. Décisions en attente

1. Valider ou remplacer **Cloudflare R2**.
2. Approuver le principe d'API média additive versionnée pour ne pas casser les routes existantes.
3. Approuver le pipeline, le schéma additif et le plan HLS/cache.
4. Statuer sur les 120 clips wger (revue droits à l'image / ShareAlike).
5. Confirmer qu'aucune autorisation Pinterest n'existe et qu'aucun média Pinterest ne doit être téléchargé/importé.
6. Autoriser explicitement le passage au LOT 3 (code, provisionnement, migration) — **aucune de ces actions n'a été commencée**.
