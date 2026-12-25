# Conception du cache Flutter intelligent — Sport Energy

- Date : **24/12/2026**
- Statut : **conception uniquement — aucune modification du code Flutter, du lecteur ou de `pubspec.yaml` dans ce lot.**
- Périmètre : cache média pour les vidéos d'exercices servies via FastAPI/B2, sans perturber la lecture locale existante ni la Computer Vision.
- Documents liés : `SPORT_ENERGY_CLOUD_MEDIA_ARCHITECTURE.md`, `SPORT_ENERGY_FASTAPI_MEDIA_API_SPEC.md`.

---

## 1. État existant vérifié (à préserver)

| Élément | État actuel | Évolution future additive |
|---|---|---|
| `lib/widgets/common/video_player_widget.dart` | `VideoPlayerWidget(videoUrl, aspectRatio, textCues)` ; `VideoPlayerController.networkUrl` ; reprise en mémoire `_resumePositions` ; plein écran ; retry ; `dispose` | Paramètres optionnels `mediaId`, `cacheKey`, `quality`, `onRefreshUrl`, `cachePolicy` ; support `file://` local pour hors-ligne ; **comportement `videoUrl` seul inchangé** |
| `lib/services/connectivity_service.dart` | `ChangeNotifier` ; booléen `isOnline` basé sur `Connectivity` | Exposer en plus le type (`wifi`/`ethernet`/`mobile`/`none`) sans casser `isOnline` |
| `lib/services/mongo_api_service.dart` | `baseUrl` via `--dart-define=MONGO_API_URL` ; JWT + refresh 401 ; méthodes JSON/bytes | Réutilisé pour `/api/media/...` |
| `lib/models/exercise.dart`, `lib/models/exercise_media.dart` | Modèles catalogue et médias existants | Modèles média dédiés ajoutés séparément |
| `pubspec.yaml` | `path_provider`, `http`, `crypto`, `videoplayer`, `connectivity_plus`, `sqflite`, etc. présents | Aucune dépendance obligatoire supplémentaire |
| Base locale principale | `sport_energy.db` (SQLite) | **Ne pas modifier** ; index de cache dédié dans le répertoire cache |

**Principe :** aucune réécriture du lecteur. Le cache est un service séparé ; le lecteur existant continue de fonctionner avec `videoUrl` sans changement.

---

## 2. Objectifs et contraintes

- Réduire l'egress B2 et les transactions Class B en réutilisant les médias déjà téléchargés.
- Permettre la reprise après interruption et une expérience hors-ligne maîtrisée.
- Respecter un budget de stockage local : **500 Mo** pour le cache média.
- Ne jamais précharger automatiquement de vidéo sur données mobiles.
- Garantir l'intégrité des fichiers et l'invalidation par version.
- Aucune clé B2, aucun bucket, aucun secret dans Flutter ; uniquement des URLs temporaires FastAPI ou des fichiers locaux.
- Distinguer clairement : cache de streaming temporaire, téléchargement partiel, téléchargement complet hors-ligne.

---

## 3. Architecture du cache

```text
VideoPlayerWidget (mode cloud optionnel)
        │
        ▼
MediaPlaybackService (JWT, /playback, /cache/manifest)
        │  URL signée opaque courte + variante + sha256 + version
        ▼
MediaCacheService (index, LRU 500 Mo, intégrité, reprise, épinglés)
        │
        ├── cache/  (fichiers vidéo + .part + index)
        ├── thumbnails/ (LRU séparé 50 Mo)
        └── optional LocalMediaCacheServer (127.0.0.1, Range) pour lecture partielle
```

### 3.1 Composants futurs

| Service | Rôle |
|---|---|
| `MediaPlaybackService` | Appelle `/api/media/exercises/{id}/playback`, choisit la qualité, renvoie `MediaPlaybackInfo` (URL, expiration, variante, SHA-256, version). Rafraîchit l'URL **une seule fois** sur 401/403/expiration. |
| `MediaCacheService` | Gère l'index, les quotas, l'éviction LRU, l'intégrité, les versions, les téléchargements partiels/complets, les statistiques. |
| `LocalMediaCacheServer` (optionnel, phase ultérieure) | Proxy HTTP local sur `127.0.0.1` port éphémère pour répondre aux requêtes `Range` de `video_player` à partir des blocs en cache et compléter les plages manquantes. Repli sûr : lecture réseau directe sans proxy. |
| `ConnectivityService` (extension) | Expose `isWifi`, `isMobile`, `isOffline` ; notifie les changements. |
| `VideoPlayerWidget` (extension additive) | Si `mediaId` fourni : utilise le cache local ; sinon comportement actuel. Affiche les états de cache/hors-ligne via le wrapper UI futur. |

---

## 4. Arborescence et index

### 4.1 Répertoires (via `path_provider`, répertoire privé de l'application)

```text
<appCache>/media_cache/
  index.json                 (ou SQLite dédié media_cache.db)
  entries/
    <mediaId>/<version>/<quality>/video.mp4
    <mediaId>/<version>/<quality>/video.mp4.part
  thumbnails/
    <mediaId>/<version>/thumbnail.webp
    thumbnails_index.json
```

- Aucune permission de stockage externe requise.
- Noms de fichiers générés à partir d'identifiants validés serveur (`mediaId`, version entière, qualité enum) ; aucune entrée utilisateur non filtrée.
- Écritures atomiques : écrire dans un fichier temporaire puis remplacer ; index sauvegardé via fichier temporaire + renommage.

### 4.2 Schéma d'index média

```json
{
  "schemaVersion": 1,
  "entries": [
    {
      "cacheKey": "bench_press_dumbbell_001_v1:v1:480p",
      "mediaId": "bench_press_dumbbell_001_v1",
      "exerciseId": "bench_press_dumbbell",
      "version": 1,
      "quality": "480p",
      "kind": "streaming_cache | partial_download | full_offline",
      "filePath": "entries/.../video.mp4",
      "totalBytes": 2840000,
      "downloadedBytes": 2840000,
      "sha256": "64-hex-characters",
      "etag": null,
      "lastAccess": "2026-12-24T18:00:00Z",
      "createdAt": "2026-12-24T17:50:00Z",
      "lastVerifiedAt": null,
      "complete": true,
      "pinnedOffline": false,
      "resumePositionMs": 12000
    }
  ]
}
```

- `sha256` provient de `/playback` ou du manifeste ; sert à vérifier l'intégrité.
- `version` fait partie de la clé ; une nouvelle version crée une nouvelle entrée.
- `downloadedBytes` et blocs complétés permettent la reprise d'un fichier partiel.
- Ne jamais stocker d'URL signée persistante dans l'index (elle expire) ; stocker uniquement la clé et redemander une URL via `/playback`.

---

## 5. Trois modes de cache à distinguer

| Mode | Définition | Stockage / éviction | Lecture | Disponibilité hors-ligne |
|---|---|---|---|---|
| **Cache de streaming temporaire** | Octets téléchargés pendant la lecture en ligne, conservés pour accélérer une relecture | Partie du quota LRU **500 Mo** ; évincé en premier par LRU ; peut être supprimé à tout moment | Flux réseau/cache | Non (sauf si complété) |
| **Téléchargement partiel** | Fichier incomplet (`.part`) avec plan de blocs ; reprise par Range après coupure | Quota LRU 500 Mo ; évincable s'il n'est pas épinglé et n'est pas en cours de lecture ; `.part` orphelins nettoyés après expiration | Reprise possible ; lecture complète seulement une fois terminé (ou via proxy local) | Non (état « partiel » explicite) |
| **Téléchargement complet hors-ligne** | Fichier complet vérifié (taille + SHA-256), téléchargé sur action explicite de l'utilisateur | Compte dans le quota **500 Mo** ; **épinglé** (`pinnedOffline=true`), exclu de l'éviction automatique ; si l'ajout dépasse 500 Mo, bloquer et demander à l'utilisateur de supprimer un épinglé ou augmenter le quota (si réglage approuvé) | Fichier local (`VideoPlayerController.file`) | **Oui**, indicateur « Disponible hors-ligne » |

> **Règle de quota :** le cache média total est plafonné à **500 Mo** (streaming + partiel + hors-ligne épinglé). Les épinglés ne sont jamais évincés automatiquement, mais ils consomment le quota ; l'utilisateur peut les supprimer manuellement. Le cache vignettes est séparé (50 Mo).

---

## 6. Politique LRU et nettoyage

### 6.1 Paramètres par défaut

| Paramètre | Valeur | Comportement |
|---|---|---|
| Taille max cache média | **500 Mo** | Somme des tailles des entrées média |
| Seuil de nettoyage | **80 % → 400 Mo** | Dès que l'usage atteint 400 Mo ou qu'une nouvelle écriture ferait dépasser 400 Mo |
| Cible d'éviction | **70 % → 350 Mo** | Évincer jusqu'à ≤ 350 Mo |
| Politique | **LRU** | Trier par `lastAccess` croissant ; mettre à jour à chaque lecture/accès |
| Exclusions | Entrée en cours de lecture, fichier `.part` actif récent, `pinnedOffline=true`, entrées dont la suppression est en cours | Jamais supprimer un épinglé automatiquement |
| Cache vignettes | **50 Mo** | Seuil 80 % (40 Mo) → cible 70 % (35 Mo), LRU séparé |
| Nettoyage des `.part` orphelins | Après 24 h sans activité ou au démarrage si non référencés | Suppression fichier + entrée |
| Stockage appareil faible | Si espace libre < seuil (ex. 200 Mo), nettoyer en priorité le cache non épinglé | Éviter `ENOSPC` |

### 6.2 Algorithme de nettoyage

1. Calculer `usage = somme(size des entrées complètes/partielles)`.
2. Si `usage >= 400 Mo` (ou nouvelle écriture > 400 Mo) :
   - trier les entrées candidates non exclues par `lastAccess` croissant ;
   - supprimer fichier + entrée jusqu'à `usage <= 350 Mo` ;
   - si `usage > 350 Mo` à cause d'épinglés, s'arrêter (ne pas supprimer les épinglés) et refuser les nouveaux téléchargements non épinglés si le quota est atteint.
3. Réécrire l'index atomiquement.
4. En cas d'échec de suppression (fichier verrouillé), marquer l'entrée `pendingDelete` et réessayer au prochain cycle ; ne jamais corrompre l'index.

### 6.3 Invariants

- Une écriture concurrente pour la même `cacheKey` est sérialisée (verrou par clé).
- Un fichier n'est marqué `complete=true` qu'après fermeture, contrôle de taille et de SHA-256.
- Toute mise à jour d'index est atomique ; un crash laisse un `.part` ou un fichier orphelin nettoyable.
- La lecture d'un épinglé est prioritaire ; ne jamais évincer le fichier en cours de lecture.

---

## 7. Versionnement et invalidation

- La clé de cache inclut `mediaId + version + quality` (ex. `bench_press_dumbbell_001_v1:v1:480p`).
- Le manifeste `/api/media/cache/manifest` fournit `version`, `sha256`, `sizeBytes` par variante et vignette.
- Au démarrage / retour réseau / ouverture d'un exercice : comparer la version locale au manifeste ; si version différente, l'ancienne entrée est marquée obsolète, plus jamais lue, puis évincée par LRU ou supprimée lors du nettoyage.
- Le jeton de lecture ne réutilise jamais une ancienne version ; `secret`/manifeste invalide les caches obsolètes.
- Les vignettes suivent la même logique (`mediaId:v1:thumb`).
- Une réponse `ETag`/`304` du manifeste limite les transferts.

---

## 8. Reprise après interruption

- **Position de lecture** : persister `resumePositionMs` par `(mediaId, version)` dans l'index ou un petit stockage dédié (ne pas modifier `sport_energy.db`), à chaque pause, toutes les ~5 s, sur `dispose`, `AppLifecycleState.paused/inactive`.
- **Coupure réseau** : mettre en pause, conserver la position ; au retour, redemander `/playback` si l'URL est expirée, puis reprendre.
- **Téléchargement partiel** : écriture dans `video.mp4.part` ; enregistrer les plages complétées (plan de blocs) ; reprise par `Range: bytes=<offset>-` ; ne jamais lire un `.part` comme fichier complet.
- **Relecture après kill de l'app** : au démarrage, récupérer la position et proposer « Reprendre à mm:ss » ; si le cache complet existe, lire localement ; sinon reprendre le flux à la position.
- **Rafraîchissement d'URL** : sur `401`/`403`/`410`/expiration, `MediaPlaybackService` redemande **une seule fois** une URL via `/playback` ; si échec → état hors-ligne/cache ou message honnête, pas de boucle.
- **Backoff** : réseau/B2 indisponible → backoff exponentiel borné (ex. 1 s, 2 s, 4 s, max 3 essais), aucun retry infini.

---

## 9. Prefetch Wi-Fi uniquement

- **Par défaut désactivé** ; activation explicite dans les réglages futurs.
- **Wi-Fi/ethernet uniquement** : prefetch de vignettes (priorité) et éventuellement du prochain petit clip autorisé, dans la limite du quota LRU.
- **Jamais de prefetch vidéo automatique sur données mobiles** ; sur mobile, téléchargement uniquement à la demande explicite de l'utilisateur, avec avertissement consommation de données.
- Vérifier `isWifi`, batterie/stockage libre (optionnel), taille estimée avant préchargement, et ne pas dépasser 400 Mo / déclencher le nettoyage.
- En cas de passage Wi-Fi → mobile pendant un prefetch : **arrêter immédiatement** le prefetch ; ne pas continuer en arrière-plan sur données mobiles.
- Les téléchargements complets hors-ligne épinglés sont toujours une action explicite de l'utilisateur (Wi-Fi recommandé, pas imposé si l'utilisateur confirme).

---

## 10. Vérification d'intégrité

- **À la fin d'un téléchargement complet** : vérifier `downloadedBytes == totalBytes` et `SHA-256(fichier) == sha256` fourni par `/playback`/manifeste. En cas d'écart : supprimer, marquer corrompu, retenter **une seule fois**, puis afficher erreur.
- **Téléchargement partiel** : vérifier la taille de chaque bloc complété ; optionnellement vérifier le hash complet à la fin ; un bloc corrompu est retéléchargé.
- **Vérification périodique** : au démarrage ou après `n` lectures, contrôler taille/SHA-256 des épinglés ; supprimer/réparer si corrompu.
- **Vignettes** : vérifier taille/SHA-256 si fourni ; en cas d'échec, retélécharger une fois puis ignorer (fallback icône).
- **Test de corruption** : modifier un octet du fichier → la vérification doit détecter et invalider ; ne jamais servir un fichier corrompu comme valide.
- **Sécurité** : ne pas faire confiance au nom de fichier ; valider les identifiants reçus du serveur ; les fichiers sont dans le répertoire privé de l'app.

---

## 11. Indicateurs hors-ligne et états UI (futurs)

| État | Signification | Affichage proposé |
|---|---|---|
| `online` | Connecté, pas de cache complet | Lecture réseau normale |
| `cacheHit` | Fichier complet disponible | Lecture locale instantanée, badge « En cache » |
| `partial` | Téléchargement interrompu/partiel | Badge « Partiel », bouton reprendre/recharger ; pas d'indicateur hors-ligne |
| `offlineAvailable` | Fichier complet épinglé | Badge « Disponible hors-ligne » ; lecture même sans réseau |
| `unavailableOffline` | Pas de cache complet et hors-ligne | Message clair « Vidéo non disponible hors-ligne » ; pas d'erreur technique |
| `expiredVersion` | Version locale obsolète | Badge « Mise à jour requise » ; lecture réseau ou re-téléchargement |
| `quotaReached` | Cache 500 Mo plein d'épinglés | Proposer de supprimer des téléchargements ou désépingler |
| `capBlocked` | Plafond B2/egress atteint (503) | Message honnête, lecture depuis cache si disponible, aucun retry infini |

---

## 12. Changement réseau et cycle de vie

- Écouter `ConnectivityService` ; sur perte : pause, conserver position, ne pas fermer le lecteur si cache local disponible.
- Sur retour : reprendre si l'utilisateur le souhaite ; renouveler l'URL si expirée (une fois).
- Wi-Fi ↔ mobile : arrêter tout prefetch ; ne pas lancer de téléchargement automatique ; la lecture en cours peut continuer à la demande (ou être mise en pause selon réglage économie de données).
- `AppLifecycleState.paused/resumed` : sauvegarder position, libérer/recréer proprement le contrôleur selon existant, ne pas laisser de fichier ouvert après `dispose`.
- `dispose` : libérer contrôleur vidéo, fermer proxy local, annuler téléchargements, vider temporaires non épinglés.
- Rotation/plein écran : conserver la position via l'index/clé média.

---

## 13. Fichiers futurs (non créés dans ce lot)

| Fichier | Action future |
|---|---|
| `lib/models/media_playback_info.dart` | Créer : `MediaPlaybackInfo`, `MediaVariant`, expiration, SHA-256 |
| `lib/services/media_playback_service.dart` | Créer : appels `/playback` + `/cache/manifest`, refresh unique |
| `lib/services/media_cache_service.dart` | Créer : index, LRU 500/80/70, épinglés, versions, intégrité, reprise |
| `lib/services/local_media_cache_server.dart` | Créer (optionnel) : proxy Range localavec repli |
| `lib/services/connectivity_service.dart` | Modifier additivement : type Wi-Fi/mobile |
| `lib/widgets/common/video_player_widget.dart` | Modifier additivement : params optionnels cache/local/refresh ; défaut inchangé |
| Pages exercice | Brancher le mode cloud seulement si média approuvé ; conserver fallback local |
| `test/services/media_cache_service_test.dart` | Créer : LRU, seuils, versions, intégrité, reprise |
| `test/services/media_playback_service_test.dart` | Créer : refresh unique, erreurs, absence de secrets |
| Tests widgets | Étendre sans casser les tests existants (130+) |

**Aucun de ces fichiers n'est créé ou modifié dans ce lot.**

---

## 14. Tests spécifiques du cache

- LRU : ajouter des entrées jusqu'à > 400 Mo → vérifier éviction jusqu'à ≤ 350 Mo, entrées récentes conservées.
- Épinglé : un épinglé n'est jamais évincé ; si quota plein d'épinglés, nouvel épinglé refusé proprement.
- Version : nouvelle version → ancienne entrée non lue, nettoyée plus tard.
- Intégrité : fichier corrompu détecté par SHA-256 → suppression + un nouvel essai max.
- Reprise : `.part` interrompu → reprise Range correcte, pas de fichier tronqué marqué complet.
- Réseau : Wi-Fi → mobile → prefetch arrêté, aucun téléchargement auto mobile.
- Manifeste : `304`/version inchangée → aucun téléchargement inutile ; version changée → invalidation.
- Vignettes : quota séparé 50 Mo, éviction indépendante, fallback propre.
- Non-régression : lecture `videoUrl` existante sans cache fonctionne comme avant ; CV non affectée.

---

## 15. Risques et parades

| Risque | Parade |
|---|---|
| Proxy local Range instable sur Android | Feature flag ; repli `networkUrl` + téléchargement complet contrôlé ; tests Infinix |
| Cache corrompu ou index incohérent | Écriture atomique, vérification taille/SHA-256, nettoyage orphelins, jamais lire `.part` comme complet |
| Dépassement stockage téléphone | Quota 500 Mo + 50 Mo vignettes, nettoyage 80 % → 70 %, alerte stockage faible |
| Prefetch mobile involontaire | Vérification `isWifi` obligatoire, opt-in, arrêt immédiat sur changement réseau |
| URL signée expirée en cours de lecture | Refresh unique via `/playback`, sinon cache/état hors-ligne, pas de boucle |
| Fuite de secret | Aucune URL signée persistée dans l'index/logs ; aucune clé B2 dans l'app |
| Régression lecteur existant | Extension additive optionnelle ; tests de non-régression et fallback local |
