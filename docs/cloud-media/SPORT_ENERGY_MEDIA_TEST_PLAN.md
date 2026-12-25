# Plan de test média Sport Energy — FastAPI / Flutter

- Date : **24/12/2026**
- Statut : **plan de test uniquement — aucun test exécuté sur du code non existant, aucune donnée/modèle/ressource cloud modifié.**
- Périmètre : passerelle média FastAPI, stockage B2 (mocké hors production), cache/lecteur Flutter, tests terrain sur Infinix HOT 20.
- Documents liés : `SPORT_ENERGY_FASTAPI_MEDIA_API_SPEC.md`, `SPORT_ENERGY_FLUTTER_CACHE_DESIGN.md`, `SPORT_ENERGY_MEDIA_MIGRATION_PLAN.md`.

---

## 1. Principes et règles de sécurité des tests

1. **Aucun test destructif en production** : pas de suppression de média, pas de saturation des plafonds B2 réels, pas de modification des collections MongoDB existantes, pas de test d'upload massif.
2. **B2 mocké** pour les pannes/plafonds (unitaires/intégration) : simuler `403 cap_exceeded`, `download_cap_exceeded`, `transaction_cap_exceeded`, `503`, timeout, `404`, `416` sans consommer le compte réel.
3. **Média de test autorisé uniquement** : après approbation des droits, utiliser un petit clip synthétique créé par l'équipe ou un média avec preuve écrite ; jamais un Pin Pinterest ou un clip wger non autorisé.
4. **Aucun secret dans les tests/logs/rapports** : ne jamais imprimer de clé, Master key, `Authorization`, URL signée complète, contenu `.env` ou signature S3.
5. **Tests non régressifs** : les 130+ tests Flutter existants et les tests backend existants doivent rester verts ; le lecteur `videoUrl` existant et la CV ne doivent pas changer.
6. **Environnement isolé** : base de test dédiée ou documents `exercise_media` de test clairement préfixés, supprimés après tests ; sauvegarde avant toute écriture éventuelle.
7. **Critère d'arrêt** : toute fuite de secret, corruption de fichier servi, accès à un média non approuvé ou dérive de coût → arrêt immédiat et rollback.

---

## 2. Niveaux de test

| Niveau | Outil / cible | Objet |
|---|---|---|
| **L0 — Statique** | `flutter analyze`, `python -m compileall`, revue | 0 problème, aucun secret dans le dépôt, config par défaut désactivée |
| **L1 — Unitaires backend** | `pytest` avec mocks boto3 / Mongo | gate de droits, signature/TTL, Range, quotas, mapping d'erreurs, redaction |
| **L2 — Intégration API** | FastAPI `TestClient` + B2/S3 mocké | contrats des endpoints, codes d'erreur, en-têtes, pagination |
| **L3 — Unitaires/widgets Flutter** | `flutter test` | cache LRU, versions, intégrité, reprise, playback service, non-régression lecteur |
| **L4 — Terrain Android** | Infinix HOT 20, FastAPI local ou déployé après approbation | lecture réelle, Range/seek, cache, réseau, hors-ligne, stockage |

---

## 3. Matrice de tests backend / API

| ID | Scénario | Niveau | Préparation | Résultat attendu |
|---|---|---|---|---|
| API-AUTH-01 | Requête sans JWT sur `/exercises`, `/playback`, `/manifest`, `/thumbnail` | L2 | client sans header | `401` `unauthorized`, aucun détail interne |
| API-AUTH-02 | JWT malformé / signature invalide | L2 | token altéré | `401` `unauthorized` |
| API-AUTH-03 | JWT expiré | L2 | token TTL court | `401` `token_expired` ; le client Flutter tente un refresh **une seule fois** |
| API-AUTH-04 | Rôle non admin sur endpoints admin futurs | L2 | JWT athlète | `403` ; en plus `MEDIA_UPLOAD_ENABLED=false` → upload indisponible |
| API-AUTH-05 | Accès média non approuvé (`production_approved=false`) | L2 | doc `exercise_media` de test | `404` générique ou `403 media_not_approved` ; aucune métadonnée sensible |
| API-AUTH-06 | Média `metadata_only` / `permission_required` | L2 | doc de test | refusé (`403 media_rights_not_allowed` ou `404`), jamais streamé |
| API-AUTH-07 | Preuve de droits expirée ou permissions incomplètes (hosting/streaming manquants) | L2 | mock doc | `403 media_rights_not_allowed` |
| API-ID-01 | `id` invalide (caractères hors `^[a-zA-Z0-9_-]{1,100}$`, traversée `../`) | L2 | requête | `400 invalid_media_id`, aucune lecture B2 |
| API-ID-02 | Identifiant inconnu | L2 | requête | `404 media_not_found` générique |
| API-TOK-01 | Jeton signé expiré | L2 | jeton TTL=1s | `401` sur `/stream/{token}` |
| API-TOK-02 | Jeton altéré / signature modifiée | L2 | modifier un octet | `401` |
| API-TOK-03 | Rejeu d'un jeton sur un autre `mediaId`/variante | L2 | jeton média A vers B | refus `401/403` ; le jeton est lié au média/variante/version |
| API-TOK-04 | Révocation : `production_approved` passé à `false` après émission | L2 | doc de test | le stream refuse immédiatement (`403/404`) |
| API-RANGE-01 | `GET` complet sans Range | L2 | mock B2 | `200`, `Content-Type: video/mp4`, `Accept-Ranges: bytes`, `Content-Length` |
| API-RANGE-02 | `Range: bytes=0-1023` | L2 | mock B2 | `206`, `Content-Range: bytes 0-1023/total`, `Content-Length: 1024`, flux par blocs |
| API-RANGE-03 | `Range: bytes=1000000-` (reprise jusqu'à la fin) | L2 | mock B2 | `206`, plage correcte |
| API-RANGE-04 | Plage invalide (`bytes=total-`, `bytes=5-2`) | L2 | mock B2 | `416 range_not_satisfiable` |
| API-RANGE-05 | Multipart ranges ou plage multiple | L2 | requête | `416`/`400` (plage unique uniquement) |
| API-RANGE-06 | Objet B2 absent alors que métadonnée existe | L2 | mock B2 `404` | `404 media_object_missing` ou `404` générique ; pas de fuite de chemin |
| API-CAP-01 | Plafond stockage/upload B2 simulé (`403 cap_exceeded`) | L2 | mock B2 | upload admin refusé, `503 media_cap_reached` ; aucun ajout de carte, aucun retry infini |
| API-CAP-02 | Plafond téléchargement B2 simulé (`403 download_cap_exceeded` ou `transaction_cap_exceeded`) | L2 | mock B2 | `/stream` → `503 media_cap_reached` ; client sert le cache ou message honnête ; pas de boucle |
| API-CAP-03 | Quota applicatif dépassé (budget stockage/egress) | L2 | compteurs mock | `503 media_quota_exceeded` |
| API-ERR-01 | B2 indisponible (`503`) ou timeout | L2 | mock | `503 media_backend_unavailable` ; backoff borné côté client ; réponse sans détail B2 |
| API-ERR-02 | Erreur MongoDB | L2 | mock | `503 media_backend_unavailable` ; pas de stack trace |
| API-RL-01 | Dépassement rate limit | L2 | rafale requêtes | `429 rate_limited` avec `Retry-After` |
| API-SEC-01 | Redaction logs/réponses | L1/L2 | capturer logs | aucun secret, aucune URL signée complète, aucun `X-Amz-Signature`, aucune clé B2 |
| API-SEC-02 | Clé B2 hors préfixe `media/` / traversée de clé | L1 | doc de test | refus avant appel B2 |
| API-SEC-03 | `Cache-Control: no-store` sur `/playback` et `/manifest` | L2 | requête | en-têtes présents |
| API-SEC-04 | Manifeste : aucune URL signée / clé stockage / preuve de droits | L2 | requête | seuls identifiants, versions, tailles, SHA-256 |
| API-MAN-01 | Manifeste paginé + filtre `since` | L2 | jeu de test | `{data, meta}` corrects ; `304` si `If-None-Match` inchangé |

---

## 4. Matrice de tests Flutter / cache

| ID | Scénario | Niveau | Préparation | Résultat attendu |
|---|---|---|---|---|
| FL-LRU-01 | Remplissage du cache au-delà de 400 Mo | L3 | fichiers synthétiques/tests avec tailles simulées | éviction LRU jusqu'à ≤ 350 Mo ; entrées récentes conservées |
| FL-LRU-02 | Entrée épinglée (`pinnedOffline=true`) | L3 | quota avec épinglés | l'épinglé n'est jamais évincé ; nouvel épinglé refusé proprement si quota 500 Mo atteint |
| FL-LRU-03 | Fichier en cours de lecture | L3 | entrée active | jamais évincée pendant la lecture |
| FL-THUMB-01 | Quota vignettes 50 Mo séparé | L3 | dépassement 40 Mo | éviction vers ≤ 35 Mo sans toucher au cache vidéo |
| FL-VER-01 | Nouvelle version dans le manifeste | L3 | v1 en cache, manifeste v2 | v1 non lue ; nouvelle clé/téléchargement ; v1 nettoyée |
| FL-VER-02 | Manifeste inchangé (`304`/même version) | L3 | cache valide | aucun téléchargement inutile, lecture locale |
| FL-INT-01 | Fichier complet vérifié | L3 | taille + SHA-256 corrects | entrée marquée `complete=true` après vérification |
| FL-INT-02 | Fichier corrompu (1 octet modifié) | L3 | altérer fichier cache | détecté par SHA-256, supprimé, nouvel essai **unique**, puis erreur si échec |
| FL-INT-03 | Taille incomplète / `.part` | L3 | fichier partiel | jamais marqué complet, jamais lu comme complet ; reprise |
| FL-RES-01 | Coupure réseau en cours de lecture | L3 + L4 | mode avion/Wi-Fi off | pause, position sauvegardée ; reprise au retour |
| FL-RES-02 | Kill de l'application puis relecture | L3 + L4 | tuer l'app à mi-vidéo | position `resumePositionMs` restaurée, proposition « Reprendre » |
| FL-RES-03 | Reprise d'un téléchargement partiel par Range | L3 | `.part` + plan de blocs | requête `Range` correcte, pas de corruption |
| FL-PLAY-01 | Cache hit / cache miss | L3 + L4 | 1re puis 2e lecture | miss : réseau ; hit : lecture locale sans requête vidéo réseau |
| FL-PLAY-02 | URL signée expirée pendant la lecture | L3 | simuler 401/403/410 | `MediaPlaybackService` redemande `/playback` **une seule fois** ; échec → état cache/hors-ligne, pas de boucle |
| FL-NET-01 | Passage Wi-Fi → mobile pendant un prefetch | L3 + L4 | prefetch actif | prefetch arrêté immédiatement ; aucun téléchargement auto sur mobile |
| FL-NET-02 | Mobile sans action explicite | L3 | démarrage sur 4G | aucun prefetch vidéo automatique |
| FL-NET-03 | Téléchargement complet hors-ligne explicite | L3 + L4 | action utilisateur | téléchargement, vérification, épinglage, badge « Disponible hors-ligne » |
| FL-UI-01 | États hors-ligne | L3/L4 | cache absent/hors-ligne | message clair « Vidéo non disponible hors-ligne », pas d'erreur technique |
| FL-UI-02 | Plafond/backend bloqué (503) | L3 | mock 503 | message honnête, lecture cache si disponible, aucun retry infini |
| FL-REG-01 | Lecteur existant avec `videoUrl` seul | L3 | widget test existant | comportement strictement inchangé |
| FL-REG-02 | Suite de non-régression | L0/L3 | projet complet | `flutter analyze` 0 problème ; 130+ tests existants verts |
| FL-SEC-01 | Aucune URL signée persistée dans l'index/logs | L3 | inspecter index/cache | aucune URL signée stockée ; aucune clé B2 dans l'app/APK |
| FL-CONC-01 | Deux écritures simultanées même clé | L3 | appels concurrents | sérialisation par clé, index cohérent, pas de fichier tronqué |

---

## 5. Tests terrain Infinix HOT 20

Configuration : APK debug/test pointant vers l'API locale du PC via l'IP Wi-Fi du réseau de test (selon la configuration projet existante) ou vers l'environnement de test approuvé. **Aucun test sur données de production non approuvées.**

| ID | Scénario | Mesures / attendus |
|---|---|---|
| FIELD-01 | Première lecture 480p/720p sur Wi-Fi | image dans un délai raisonnable, pas de crash, pas de rebuffering prolongé ; noter temps de 1re image, données consommées |
| FIELD-02 | Lecture sur 4G/partage mobile | lecture réseau à la demande uniquement, aucun prefetch automatique |
| FIELD-03 | Seek avant/arrière et reprise | requêtes Range correctes, reprise précise, pas de gel |
| FIELD-04 | Cache hit après 1re lecture Wi-Fi | 2e lecture locale, badge « En cache », pas de requête vidéo réseau |
| FIELD-05 | Coupure Wi-Fi en pleine lecture puis rétablissement | pause/message clair, position conservée, reprise correcte |
| FIELD-06 | Mode avion avec/sans téléchargement épinglé | épinglé lisible hors-ligne ; sinon message « non disponible hors-ligne » |
| FIELD-07 | Téléchargement complet hors-ligne puis suppression manuelle | épinglage vérifié, suppression libère le quota, index cohérent |
| FIELD-08 | Rotation, plein écran, arrière-plan/retour | position conservée, lecteur libéré/recréé sans fuite, pas de crash |
| FIELD-09 | Kill de l'app puis réouverture | reprise proposée à la position sauvegardée |
| FIELD-10 | Cache proche du quota (ajout de médias de test jusqu'à > 400 Mo) | éviction LRU vers ≤ 350 Mo, épinglés conservés, stockage maîtrisé |
| FIELD-11 | Stockage téléphone faible | nettoyage prioritaire du cache non épinglé, pas de crash `ENOSPC` |
| FIELD-12 | Passage Wi-Fi ↔ mobile | prefetch arrêté, aucun téléchargement auto, comportement lecture conforme au réglage |
| FIELD-13 | Mode économie de données | lecture contrôlée, pas de téléchargement automatique |
| FIELD-14 | Test d'erreur 503/cap simulé (serveur de test) | message honnête, cache utilisé si présent, aucun retry infini |
| FIELD-15 | Vérification absence de secrets | inspecter logs/stockage app : aucune clé B2, aucune URL signée persistée |

Seuils de performance : à établir avec une ligne de base réelle (réseau local/Wi-Fi/4G). Objectifs indicatifs : lancement de lecture fluide, pas de rebuffering continu, consommation egress cohérente avec la taille du clip, mémoire stable après plusieurs lectures/rotations.

---

## 6. Tests de droits et de gouvernance

| ID | Scénario | Attendu |
|---|---|---|
| GOV-01 | Audit des 406 Pins | 279 `permission_required`, 127 `pending_verification`, 0 autorisé, tous `metadata_only` (état actuel) |
| GOV-02 | Tentative de lecture d'un Pin non autorisé | refus avant tout accès/stockage ; aucune migration automatique |
| GOV-03 | Média avec preuve incomplète | `production_approved=true` impossible ; gate refuse la lecture |
| GOV-04 | Retrait de droits | désactivation immédiate : `/playback` et `/stream` refusent ; cache invalidé via manifeste |
| GOV-05 | Vérification finale avant mise en service | sauvegarde MongoDB, bucket privé, clés séparées, plafonds actifs, Event Notifications off, 0 secret, 0 moyen de paiement |
| GOV-06 | Rollback unitaire | média retiré, métadonnée supprimée/désactivée, manifeste invalidé, cache purgé |

---

## 7. Preuves et rapports attendus

- Sortie `flutter analyze` (0 problème) et `flutter test` (130+ passés + nouveaux tests).
- Sortie `pytest` backend avec mocks (aucune connexion B2 réelle).
- Journal de tests terrain (ID, date, appareil Infinix HOT 20, build, résultat, mesure).
- Vérification redaction (grep des logs/réponses sur motifs de secrets).
- Captures/notes sans secret ni URL signée complète.
- Liste des anomalies et décisions ; aucun secret dans les artefacts.

---

## 8. Critères de sortie (exit criteria)

1. Tous les tests L0/L1/L2/L3 passent ; 0 régression sur les 130+ tests Flutter et la CV.
2. Tous les tests de sécurité (auth, droits, jeton, Range, redaction) passent.
3. Les tests terrain critiques (FIELD-01 à FIELD-07, FIELD-12, FIELD-14) sont validés sur Infinix HOT 20.
4. Aucun test n'a déclenché de plafond réel, aucune carte ajoutée, aucune donnée de production modifiée.
5. Rollback testé sur un média de test autorisé.
6. Un média au moins dispose de droits vérifiés et approuvés — **aujourd'hui 0 : les tests d'ingestion réelle restent bloqués**.
