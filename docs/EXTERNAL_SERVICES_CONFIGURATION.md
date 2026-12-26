# Configuration des services externes — Sport Energy

> Objectif : préparer la mise en service des intégrations **sans blocage du
> développement** et **sans jamais révéler de secret** dans ce dépôt, les
> rapports ou les commits.
>
> Le propriétaire fournit les valeurs via un **gestionnaire de secrets** ou des
> **variables d'environnement serveur**. Aucune valeur réelle ne doit être
> écrite ici, ni dans `server/.env`, ni dans un commit.

---

## 1. Règles générales

- Aucun secret en clair : uniquement des **noms de variables** et la **liste des
  accès nécessaires**.
- Principe du moindre privilège : une clé par service, portée limitée au strict
  nécessaire (base, bucket, scopes).
- Rotation possible : documenter pour chaque clé l'usage et le propriétaire.
- Les tests hors-ligne (mode `SPORT_ENERGY_TEST_MODE=mock`, `flutter test`)
  fonctionnent **sans** ces accès ; ils ne doivent jamais dépendre d'un service réel.
- **Vérification lecture seule** de l'état des accès (jamais de valeur affichée) :
  `python backend/scripts/verify_integrations.py` (configuration) puis
  `--probe` (sondes réseau en lecture seule pour les services déjà configurés).
  À exécuter après chaque fourniture d'accès.

---

## 2. MongoDB Atlas

| Élément requis | Détail |
| --- | --- |
| Chaîne de connexion | URI `mongodb+srv://…` d'un utilisateur applicatif dédié (base `sport_energy`). |
| Rôle utilisateur | `readWrite` sur `sport_energy` uniquement (pas d'`admin`). |
| Réseau | IP de l'environnement d'exécution autorisée (allowlist), ou Private Endpoint. |
| Nom de variable attendu | selon `backend/app/db.py` (ex. `MONGODB_URI`, `MONGODB_DB`). |

- **Blocage connu** : handshake TLS `TLSV1_ALERT_INTERNAL_ERROR` → IP à autoriser.
- Vérification prévue : `python backend/scripts/ensure_indexes_cli.py --dry-run`
  puis `--apply` (additif, idempotent, non destructif).

---

## 3. Backblaze B2 (stockage média)

| Élément requis | Détail |
| --- | --- |
| Application Key ID / Key | Clé applicative **limitée au bucket média** (`readWrite` sur ce bucket). |
| Bucket | `bucketId` / `bucketName` (média Sport Energy). |
| Endpoint S3 | `s3.<region>.backblazeb2.com`. |
| Variables attendues | noms selon `server/` / FastAPI (ex. `B2_KEY_ID`, `B2_APPLICATION_KEY`, `B2_BUCKET`, `B2_ENDPOINT`). |

- Vérification prévue : lecture/écriture d'un objet de test dans un **bucket non
  de production** d'abord (aucune donnée réelle).
- Cf. `docs/cloud-media/BACKBLAZE_*` pour l'état et les capacités déjà auditées.

---

## 4. Pinterest (métadonnées uniquement)

| Élément requis | Détail |
| --- | --- |
| App (client) ID / Secret | OAuth 2.0, portée **lecture de métadonnées épingles uniquement**. |
| Jeton d'accès app | À fournir hors dépôt. |
| Mode d'intégration autorisé | **Confirmé** : récupération de métadonnées/URL, **aucun téléchargement ni republication** non autorisés. |

- Respect des droits : uniquement métadonnées + référence à la source ; la
  distribution des médias reste soumise aux licences (cf.
  `docs/cloud-media/MEDIA_RIGHTS_VERIFICATION_REPORT.md`).

---

## 5. Fournisseur IA

| Élément requis | Détail |
| --- | --- |
| Clé API | Fournie hors dépôt (variable serveur), **jamais** côté client mobile. |
| Base URL | Endpoint compatible (ex. OpenRouter `baseUrl`) si applicable. |
| Modèle | Identifiant du modèle autorisé. |
| Quota / budget | Plafond mensuel + limite par utilisateur (cf. P9/B4). |

- **Blocage connu** : crédits OpenRouter épuisés → repli local déterministe.
- Sécurité : la clé reste **serveur** ; le mobile appelle FastAPI, jamais le
  fournisseur directement.

---

## 6. Ce qui NE doit jamais être committé

- Toute valeur de clé, secret, jeton, URI avec identifiants, mot de passe.
- Les fichiers `.env` (déjà exclus). Le scan `scripts/check_secrets.py` doit
  rester vert avant chaque commit.

---

## 7. État des dépendances (résumé)

État vérifié en Session 15 via `backend/scripts/verify_integrations.py`
(lecture seule, aucun secret affiché). Les **hôtes** sont joignables via le
proxy egress (contrôle HTTP), mais **aucun accès n'est authentifié** :

| Service | Réseau joignable ? | Accès fourni/configuré ? | Blocage | Débloque |
| --- | --- | --- | --- | --- |
| MongoDB Atlas | ✅ | non | `blocked_config` (MONGODB_URI absent) | validation backend live, `--apply` index |
| Backblaze B2 | ✅ (`s3.*.backblazeb2.com` : 403) | non | `blocked_config` (endpoint/région/clés) | upload/serving média réel |
| Pinterest | ✅ (API : 401) | non (live) | `limited` (métadonnées seules) | récupération métadonnées média |
| Fournisseur IA | ✅ (`/models` : 200) | non (crédits) | `blocked_config` (clé absente) | fonctionnalités IA génératives réelles |

Preuve de non-régression : `python -m pytest backend/tests -q`
(`SPORT_ENERGY_TEST_MODE=mock`) → **120 passed, 22 skipped, 0 failed**.
