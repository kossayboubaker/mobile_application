# LOT 0 — Audit de l'existant (lecture seule)

- Date de l'audit : 24/12/2026
- Branche observée : `phase/complete-remaining-work`
- Mode : lecture seule sur le code, la configuration, MongoDB Atlas, les fichiers locaux et l'inventaire Pinterest.
- Statut : **LOT 0 terminé — aucune modification de code, de configuration, de base de données ou de média n'a été effectuée.**
- Documents produits par cet audit : `docs/cloud-media/LOT_0_PROJECT_AUDIT.md`, `docs/cloud-media/MEDIA_RIGHTS_VERIFICATION_REPORT.md`, `docs/cloud-media/AUTHORIZED_MEDIA_CATALOG.json`, `docs/cloud-media/CLOUD_STORAGE_PROVIDER_COMPARISON.md`, `docs/cloud-media/CLOUD_MEDIA_ARCHITECTURE.md`.

> **Mise à jour 24/12/2026 — migration Pinterest → Backblaze B2** : Backblaze B2 est désormais activé en palier gratuit (aucun moyen de paiement, aucun bucket créé, aucune clé applicative restreinte générée). Voir `docs/cloud-media/PINTEREST_B2_LOT_0_AUDIT.md`, `docs/cloud-media/PINTEREST_B2_LOT_1_RIGHTS.md` et `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` pour l'audit LOT 0/LOT 1 de la migration B2. La recommandation R2 ci-dessous reste l'historique de l'audit initial ; la cible actuelle est B2.

> Aucune valeur de secret, clé d'API, mot de passe ou jeton n'est reproduite dans ce rapport. Les fichiers `.env` n'ont pas été recopiés.

---

## 1. Synthèse exécutive

Sport Energy dispose déjà d'un catalogue d'exercices fonctionnel et d'un stockage vidéo **local**, mais ne dispose d'**aucune brique de médiathèque cloud** :

| Domaine | État audité | Écart avec la cible |
|---|---|---|
| Catalogue Flutter | 958 exercices chargés depuis `feature_content` MongoDB via `ExerciseCatalogRepository` | Catalogue chargé en mémoire en une requête; médiathèque paginée non branchée |
| Lecteur vidéo Flutter | `VideoPlayerWidget` avec `VideoPlayerController.networkUrl` | Pas de HLS adaptatif, pas de cache segmentaire, pas de sélection de qualité |
| Backend FastAPI | Version `0.2.0`, routes catalogue publiques, CV protégé | Aucun endpoint de médiathèque signée, aucun SDK stockage objet |
| Stockage objets | **Aucun fournisseur configuré** (ni R2, ni S3, ni B2, ni MinIO) | Tout le stockage média cible reste à concevoir et provisionner après approbation |
| Vidéos existantes | 120 clips wger locaux (~1,08 Go), 92 exercices, licence CC-BY-SA 4.0 déclarée | Droits à l'image des personnes non établis; pas de validation production; doublon SHA-256 à traiter |
| MongoDB Atlas | 18 collections, base `sport_energy` | Pas de schéma `media`/`rights`/`source` cloud, pas d'index média dédié |
| Pinterest | 406 Pins inventoriés, conservés intégralement | **0 autorisation de réutilisation**; 0 téléchargement; références en métadonnées uniquement |
| Computer Vision | Système caméra local + FastAPI + MongoDB `cv_sessions` | À préserver séparément; ne pas remplacer |
| Personnage 3D | Visionneuse GLB anatomique séparée | À préserver séparément; aucune intégration automatique avec les vidéos |

**Recommandation cloud (LOT 2)** : **Cloudflare R2** en stockage objet privé principal (sortie réseau gratuite, API S3, URLs présignées, palier gratuit), avec **Backblaze B2** comme alternative de coût et **AWS S3** comme option riche mais plus coûteuse en bande passante. Voir `CLOUD_STORAGE_PROVIDER_COMPARISON.md`. Aucun compte, bucket ou paiement n'a été créé.

---

## 2. État Git et sauvegardes

- Le dépôt contient des modifications et fichiers non suivis préexistants, dont les documents `PROMPT_IDE_SPORT_ENERGY.md` et `SPORT_ENERGY_MASTER_SPEC.md` (à ne pas commiter sans demande explicite).
- Cet audit n'a modifié aucun fichier existant. Les seuls fichiers créés sont les livrables documentaires du dossier `docs/cloud-media/`.
- Aucun commit n'a été créé.
- Aucune écriture MongoDB, aucun téléchargement Pinterest, aucune suppression de fichier, aucune provision cloud.

---

## 3. Audit Flutter

### 3.1 Dépendances et configuration

- SDK Dart : `^3.9.2`.
- Dépendances pertinentes pour les médias : `provider`, `http`, `sqflite`, `video_player` (`^2.9.2`, version verrouillée `2.14.1`, plugin Android `video_player_android 2.13.0`), `connectivity_plus`, `flutter_secure_storage`, `camera`, `model_viewer_plus`.
- **Absence confirmée** de paquet HLS, cache vidéo segmentaire, stockage cloud objet ou lecteur alternatif dans `pubspec.yaml`.
- Assets déclarés dans `pubspec.yaml` : `assets/data/`, `assets/images/posters/`, `assets/models/`. Aucun dossier `assets/exercises/` de vidéos locales.
- `android/app/src/main/AndroidManifest.xml` : permissions `INTERNET` et `CAMERA`, `hardwareAccelerated=true`. Aucune permission de stockage externe, aucune configuration de cache média ou de sécurité réseau dédiée.

### 3.2 Catalogue et pages exercices

- `lib/services/exercise_catalog_repository.dart` :
  - charge `feature-content?feature=exercise_catalog&locale=fr&role=all` via `MongoApiService` ;
  - parse les `payload` d'exercices et conserve un cache mémoire `_cachedExercises` ;
  - résout les vidéos locales commençant par `/media/` en préfixant `MongoApiService.baseUrl` ;
  - accepte les objets média distants si URL HTTPS + licence + source + auteur sont présents.
- `lib/pages/workout/exercice_library_page.dart` : liste le catalogue, recherche et filtre par catégorie côté client, route vers `/exercice/detail`.
- `lib/pages/workout/exercice_detail_page.dart` : affiche l'exercice reçu en argument, sinon retombe sur `ExerciseDataService.getExercises()`, puis affiche `VideoPlayerWidget(videoUrl: exercise.videoUrl, textCues: exercise.instructions)`.
- `lib/services/exercise_data.dart` : **liste codée en dur héritée** avec images Unsplash et commentaire indiquant que la licence reste à vérifier pour un usage commercial. Ce fallback reste référencé par la page détail et `muscle_map_page.dart` : c'est un risque de droits et de maintenance à traiter dans un lot ultérieur, sans le supprimer sans validation.
- Le catalogue actif `assets/data/exercise_catalog.json` contient 958 enregistrements (dont 89 vidéos et 40 images, toutes hébergées sur `wger.de` avec métadonnées de licence).

### 3.3 Lecteur vidéo et cache

- `lib/widgets/common/video_player_widget.dart` :
  - crée un `VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))` ;
  - pas de configuration HLS, pas de contrôle de qualité, pas de cache disque ;
  - positions de reprise stockées dans une `Map` en mémoire `_resumePositions` par URL (perdues à la fermeture de l'application) ;
  - gestion erreur + bouton retry (l'ancien contrôleur est libéré), mute, plein écran paysage, repères textuels non synchronisés avec la vidéo ;
  - libération du contrôleur prévue via `dispose()`.
- `lib/services/connectivity_service.dart` : suit uniquement l'état en ligne/hors-ligne via `connectivity_plus`; aucune politique Wi-Fi vs données mobiles ni préchargement.
- `lib/services/offline_queue_service.dart` : base SQLite séparée `sport_energy_queue.db` pour la file d'attente IA hors-ligne; **aucun rapport avec un cache média**.
- `lib/services/database_helper.dart` (version 13) : tables `users`, `workouts`, `meals`, `pain_reports`, `rpe_sessions`, `pose_sessions`, `meal_analyses`, `completed_sessions_local`, `water_tracking`, `teams`. **Aucune table de cache média, d'index de segments ou de versions de média.**

### 3.4 Computer Vision et 3D côté Flutter

- La caméra et l'analyse de pose locale (ML Kit + moteur de pose Dart) sont distinctes du lecteur vidéo.
- La visionneuse 3D (`model_viewer_plus` / assets `assets/models/`) est séparée de la médiathèque et du CV.
- Aucun de ces composants n'a été modifié; ils restent hors périmètre du pipeline média cloud.

---

## 4. Audit FastAPI

### 4.1 Structure et configuration

- FastAPI `0.115.0`, version applicative `0.2.0`.
- Routes montées sous `/api`; documentation `/api/v1/docs`, OpenAPI `/api/v1/openapi.json`.
- Routeurs inclus : `health`, `auth`, `users`, `catalog`, `health_data`, `admin`, `athlete_profile`, `athlete_measurements`, `athlete_goals`, `athlete_classification`, `athlete_analytics`, `athlete_cv`, plus proxy de repli Express.
- `backend/app/config.py` : Paramètres `mongodb_uri`, `mongodb_db`, `fastapi_port`, `cors_origins`, JWT, OpenRouter, `express_fallback_url`, admin. **Aucun paramètre S3/R2/B2, bucket, CDN ou clé de signature média.**
- `backend/requirements.txt` : FastAPI, Uvicorn, PyMongo, Pydantic Settings, bcrypt, PyJWT, httpx, python-multipart. **Aucun SDK `boto3` ou équivalent stockage objet.**
- `backend/app/security.py` : JWT HS256, bcrypt, `require_user`, `require_roles`, `get_optional_user`.

### 4.2 Routes catalogue existantes

`backend/app/routers/catalog.py` expose aujourd'hui, **sans authentification obligatoire** :

- `GET /api/exercises` : filtres `q`, `category`, `equipment`, `difficulty`, `muscle`; pagination `limit` (50 par défaut, max 200) et `offset`; réponse `{items, total, limit, offset}`.
- `GET /api/exercises/{exercise_id}` : recherche par `id`; 404 « Exercice introuvable. ».
- `GET /api/videos` : filtres `exerciseId`, `split`, `primary=true`, `mapped=true`; pagination.
- `GET /api/feature-content` : filtre `feature` requis, `locale` défaut `fr`, `role` défaut `all`; uniquement `is_published != False`.
- `GET /api/foods`.

**Conséquence de conception** : les chemins `/api/exercises`, `/api/exercises/{exercise_id}` existent déjà avec des contrats publics. Les futurs endpoints média ne doivent pas casser ces contrats. Une version additive (`/api/v2/...` ou `/api/media/...`) ou une extension rétrocompatible est à valider avant implémentation ; voir `CLOUD_MEDIA_ARCHITECTURE.md`.

### 4.3 Vidéo et Computer Vision

- `backend/app/routers/athlete_cv.py` : routes CV protégées par `require_user` :
  - `GET /api/athlete/cv/exercises`
  - `GET /api/athlete/cv/anatomy`
  - `POST /api/athlete/cv/analyze`
  - `POST /api/athlete/cv/analyze-video`
  - `GET /api/athlete/cv/sessions`, `/sessions/{id}`, `/analytics`.
- `backend/app/cv/video_analysis_service.py` : analyse vidéo temporaire uniquement; `MAX_VIDEO_BYTES = 25 MiB`, `MAX_VIDEO_SECONDS = 60`, `MAX_ANALYZED_FRAMES = 600`, MediaPipe Pose Landmarker lite, OpenCV, fichier temporaire supprimé; 503 si MediaPipe indisponible. **Aucun stockage permanent de vidéo.**
- Aucun endpoint média cloud, aucune signature d'URL, aucun transcodage HLS, aucun contrôle de publication média.

### 4.4 Proxy Express

- `backend/app/routers/proxy.py` : redirige les routes inconnues vers Express si `EXPRESS_FALLBACK_URL` est configuré; timeout 90 s; corps max 8 Mio; relaie `content-type`, `retry-after`, `cache-control`. Ce n'est pas une couche de médiathèque signée.

---

## 5. Audit Express (repli)

- `server/src/server.js` :
  - `app.use('/media/videos', express.static(config.videoDir, { fallthrough: false }))` : **les vidéos locales `data/raw/videos` sont servies statiquement et publiquement**.
  - Helmet avec `crossOriginResourcePolicy: cross-origin`; CORS avec liste blanche; HTTPS forcé en production; limite JSON 8 Mo.
- `server/src/config.js` : `videoDir = data/raw/videos`, `dataDir = data`. Aucune configuration cloud/objet/CDN.
- `server/src/routes.js` : routes catalogue publiques comparables à FastAPI, plus `/health` et `/ml/report` réservé admin.
- Aucun mécanisme d'authentification ou d'URL signée sur `/media/videos` aujourd'hui.
- Express reste le repli tant qu'aucune coupure n'est validée (règle de gouvernance existante).

---

## 6. Audit MongoDB Atlas (lecture seule)

Base : `sport_energy`. Client PyMongo configuré avec `serverSelectionTimeoutMS=5000`, `tz_aware=True`. Aucune écriture, aucun index créé.

### 6.1 Collections (18) et comptages live

| Collection | Documents |
|---|---:|
| `athlete_activity_history` | 3 |
| `athlete_assessments` | 2 |
| `athlete_profiles` | 1 |
| `body_measurements` | 3 |
| `cv_sessions` | 1 |
| `exercises` | 958 |
| `feature_content` | 1039 |
| `fitness_goals` | 1 |
| `foods` | 3554 |
| `meal_logs` | 15 |
| `password_resets` | 0 |
| `publication_comments` | 0 |
| `publications` | 0 |
| `refresh_sessions` | 84 |
| `sessions` | 11 |
| `users` | 10 |
| `videos` | 120 |
| `water_tracking` | 15 |

Écart documentaire à noter : la documentation antérieure mentionne 1035 `feature_content`; la valeur live auditée est **1039** (dont 958 `exercise_catalog`, 70 `tunisian_dishes`, 7 `home_categories`, 4 `campaigns`).

### 6.2 Index existants pertinents

- `exercises` : `_id_`, `name_1`, `name_fr_1`, `category_1`, `equipment_1`, `difficulty_1`.
- `videos` : `_id_`, `exercise_id_1`.
- `feature_content` : `_id_`, `feature_content_lookup` (index composé de la clé de recherche de contenu).
- `foods` : `_id_`, `name_1`, `source_1`.
- `users` : `_id_`, unique `email_1`.
- `refresh_sessions` : `_id_`, unique `tokenHash_1`, `userId_1`, `familyId_1`, `expiresAt_1`.
- `sessions` : `_id_`, `athlete_id_1_completed_at_-1`.
- `meal_logs` : `_id_`, `userId_1_analyzedAt_-1`.
- `water_tracking` : `_id_`, unique `userId_1_date_1`.
- `cv_sessions` et plusieurs collections Phase 3 : `_id_` seulement.

### 6.3 Données exercices et vidéos

- `exercises` : 958 documents. 89 possèdent un champ `video` non nul.
- `feature_content` pour `exercise_catalog:fr:all:published=true` : 958 payloads; 89 avec `payload.video != null`, 40 avec `payload.image != null`.
- Exemple `ex_hammer_curls` : possède image, vidéo, `local_video` de la forme `/media/videos/272_227.mp4`, SHA, licence CC-BY-SA 4, auteur Goulart, durée 10,37 s.
- `videos` : 120 documents, tous licence `CC-BY-SA 4`, total **1 082 624 067 octets**, durée cumulée 1949,58 s; 120 `local_url`, 120 `url`, 117 `catalog_match`, 92 `is_main`, 92 `exercise_id` distincts. Catégories présentes : `arms`, `back`, `chest`, `legs`, `shoulders`, `strength`.
- Aucun champ cloud (`storageProvider`, `storageKey`, `hlsMasterKey`, `rightsStatus`, `authorizationEvidence`, etc.) n'existe dans ces collections.

### 6.4 Collections CV

- `cv_sessions` : 1 document; aucune donnée média permanente. Le système CV reste fonctionnel et séparé.

---

## 7. Audit des médias locaux et de leurs droits

### 7.1 Catalogue applicatif

`assets/data/exercise_catalog.json` (1 329 677 octets) :

- 958 enregistrements.
- 40 images : toutes sur `wger.de`; licences CC-BY-SA 3 (23) et CC-BY-SA 4 (17).
- 89 vidéos : toutes sur `wger.de`, licence `CC-BY-SA 4`, auteur `Goulart`; durées de 6,28 s à 45,93 s; total 1 477,44 s.
- Aucun `localVideo` dans ce catalogue applicatif.
- Sources de métadonnées : Free Exercise DB (876, Unlicense), wger (82 : CC-BY-SA 3 46, CC-BY-SA 4 34, CC0 2).
- Catégories : strength 678, mobility 123, plyometrics 61, legs 19, back 17, arms 17, shoulders 15, cardio 14, chest 14.
- Difficulté : débutant 525, intermédiaire 376, avancé 57.

### 7.2 Clips locaux `data/raw/videos`

`data/processed/video_catalog.json` :

- 120 clips, total **1 082 624 067 octets**, durée cumulée 1949,58 s.
- 120/120 fichiers locaux présents et sondés avec succès (OpenCV); aucun échec de probe.
- 120/120 licence CC-BY-SA 4, hébergement `wger.de`, auteur `Goulart`.
- 117 clips associés au catalogue (`catalog_match`), 3 non mappés : `802_210.mp4`, `803_234.mp4`, `1773_162.mp4`.
- 92 exercices couverts, 92 clips principaux, 28 clips supplémentaires.
- **Doublon de contenu** : `475_244.mp4` (video_id 244) et `477_243.mp4` (video_id 243) partagent le même SHA-256 `5a3fb61c9d2b0c5e8f6fd77208728c84579c95ca0c2216fbe9e7eb7555201208` et la même taille 14 221 088 octets. 119 SHA-256 uniques sur 120 fichiers.
- `data/manifests/wger_videos_downloaded.json` : 120 téléchargés, 0 échec, licence « CC-BY-SA 4.0 (attribution + ShareAlike per video) », note explicite indiquant que le manifeste ne règle pas les droits de personnalité/publicité des personnes filmées.

### 7.3 Évaluation des droits wger (pour mémoire)

- Le registre `docs/data/DATA_SOURCE_REGISTER.md` et `docs/data/DATASET_LICENSES.md` documentent la licence CC-BY-SA 4.0 avec attribution, acceptée pour la diffusion; usage recherche pour l'entraînement; droits à l'image et de publicité des personnes **non résolus**; pas d'avis juridique indépendant.
- Dans le nouveau référentiel de statuts, ces 120 clips sont donc classés `authorized_for_download` (téléchargement local déjà réalisé) mais **pas éligibles au pipeline de production cloud** tant que les droits à l'image et les implications ShareAlike des transcodages HLS ne sont pas validés.
- Aucun de ces clips n'est actuellement dans le cloud, ni référencé par une URL signée.

### 7.4 Autre écart de données

- `data/processed/exercise_catalog.json` contient 961 entrées (961 identifiants uniques), 873 images, 92 clips vidéo, contre 958 entrées dans le catalogue applicatif. L'écart de 3 entrées est à documenter avant toute migration; ne pas écraser ces fichiers.

---

## 8. Écarts par rapport à l'architecture cible

| Exigence cible | Existant | Écart / gravité |
|---|---|---|
| Stockage objet privé (R2/S3/B2) | Aucun fournisseur configuré | **Bloquant** : à provisionner après approbation |
| Métadonnées Mongo, fichiers hors Mongo | Mongo stocke les métadonnées; vidéos locales dans `data/raw/videos` | Conforme sur le principe; pas de références cloud signées |
| Bucket privé + URLs signées courtes | Express sert `/media/videos` publiquement | **Élevé** : ne répond pas à la politique de sécurité cible |
| API média authentifiée (`/media`, `/playback`) | Aucune; catalogue public | **Élevé** : à ajouter sans casser `/api/exercises` existant |
| Pipeline de traitement (validation, probe, thumbnails, transcodage, SHA-256, doublons, upload, vérification) | Scripts locaux préparation datasets; pas de pipeline cloud, pas de transcodage HLS | **Élevé** : à concevoir et implémenter après approbation |
| HLS adaptatif 480p/720p | Lecture directe d'un fichier via `video_player` | **Élevé** : non implémenté |
| Cache vidéo segmentaire intelligent (LRU, 500 Mo, Wi-Fi) | Aucun cache disque; reprise en mémoire uniquement | **Élevé** : à concevoir et vérifier la compatibilité des paquets |
| Détection de doublons | SHA-256 présent dans `video_catalog.json`; un doublon détecté | Partiel : à intégrer au pipeline et à résoudre avant import |
| Validation des droits | Statuts présents pour wger dans les registres; aucun statut structuré par média dans Mongo | **Élevé** : modèle `rights` à ajouter; gate obligatoire avant upload |
| Schéma `exercises` enrichi (`media`, `source`, `rights`) | Champs existants sans `media`/`rights` structurés | À concevoir de façon additive; aucune écriture faite |
| Pagination / lazy loading | `/api/exercises` paginé; `ExerciseCatalogRepository` charge tout le catalogue | Media API devra paginer; ne pas charger toute la médiathèque en mémoire |
| Rate limiting | Limiteurs existants sur auth/AI; rien sur le catalogue | À ajouter sur les endpoints média |
| Logs sans secrets | Pas de SDK cloud donc pas de fuite actuelle | Exigence à respecter dès l'implémentation |
| Flutter : états chargement/erreur/retry, cache, disposition | partiellement présent dans `VideoPlayerWidget`; pas de cache | À compléter pour HLS/cache |
| Séparation CV / 3D / médiathèque | Effective aujourd'hui | À préserver |
| Fallback legacy `ExerciseDataService` | Liste codée en dur avec images Unsplash à licence incertaine | **Moyen** : risque de droits résiduel; à traiter après approbation |

---

## 9. Risques identifiés

1. **Droits Pinterest** : aucune autorisation documentée pour les 406 Pins; les titres mentionnent des marques/créateurs tiers (DEMIC, Fitonomy, etc.). Aucun téléchargement ni import ne doit avoir lieu.
2. **Droits wger** : licence CC-BY-SA documentée mais droits à l'image/publicité non résolus et obligations ShareAlike à cadrer pour les dérivés HLS.
3. **Fallback hérité** : `ExerciseDataService` expose des URLs Unsplash et un commentaire de licence à vérifier; ce n'est pas un média autorisé pour la production.
4. **Stockage local public** : Express expose `/media/videos` sans authentification; la migration future devra préserver la compatibilité sans exposer le bucket privé.
5. **Doublon vidéo** : un doublon SHA-256 existe déjà dans le corpus wger; le pipeline devra le détecter et éviter une double facturation/stockage.
6. **Écarts de comptage** : `feature_content` 1039 vs 1035 documenté; 961 entrées `data/processed/exercise_catalog.json` vs 958 applicatif. À réconcilier avant migration.
7. **Compatibilité HLS/cache** : `video_player` ne fournit pas nativement le cache segmentaire demandé; un composant compatible Android/ExoPlayer devra être évalué et testé sur l'Infinix HOT 20 avant toute affirmation.
8. **Charge mémoire** : le catalogue actuel charge 958 exercices en mémoire; la future médiathèque devra rester paginée et ne jamais charger tout le catalogue vidéo.
9. **Aucune sauvegarde cloud/Mongo** : toute future migration devra commencer par une sauvegarde vérifiée; aucune écriture production sans approbation.

---

## 10. Modifications effectuées et décisions attendues

### 10.1 Modifications

- **Aucune modification** de code Flutter, FastAPI, Express, MongoDB, de configuration, de secret ou de média.
- **Aucun téléchargement** Pinterest, **aucun upload** cloud, **aucune création de compte**.
- **Aucun commit** Git.
- Création uniquement des rapports et du catalogue JSON dans `docs/cloud-media/`.

### 10.2 Décisions demandées avant LOT 3

1. Valider **Cloudflare R2** comme fournisseur cible (ou choisir Backblaze B2 / AWS S3 / autre).
2. Approuver la politique de livraison : bucket privé, URLs présignées à durée courte, pas de credentials dans Flutter.
3. Approuver la stratégie de chemins API additive (ex. `/api/v2/...` ou `/api/media/...`) pour ne pas casser les routes existantes.
4. Valider la politique de droits : seuls les médias avec `authorized_for_reuse` et validation des droits à l'image entrent en production; les 406 Pins restent `metadata_only`/`permission_required`.
5. Valider le traitement des 120 clips wger (validation juridique des droits à l'image et ShareAlike avant hébergement/reproduction).
6. Valider le plan HLS + cache Flutter et le protocole de test sur Infinix HOT 20 avant code.
7. Confirmer qu'aucun passage en production et aucune coupure d'Express ne sont autorisés à ce stade.
