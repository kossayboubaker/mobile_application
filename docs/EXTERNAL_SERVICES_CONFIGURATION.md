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
  `python backend/scripts/verify_integrations.py` (configuration), puis
  `--network` (joignabilité HTTPS sans credential), puis `--probe` (sondes
  authentifiées en lecture seule pour les services déjà configurés).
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

## 6. E-mails transactionnels (SMTP)

| Élément requis | Détail |
| --- | --- |
| Hôte / port | `SMTP_HOST` / `SMTP_PORT` (ex. 587 + STARTTLS). |
| Identifiants | `SMTP_USER` / `SMTP_PASSWORD` (fournis hors dépôt, jamais committés). |
| Expéditeur | `SMTP_FROM` (ex. `no-reply@sportenergy.tn`). |
| Base des liens | `APP_BASE_URL` (ex. `https://app.sportenergy.tn`) pour construire le lien de réinitialisation. |
| Mode | `MAIL_MODE` : `auto` (défaut) → SMTP **seulement** si `SMTP_HOST` est fourni, sinon aucun envoi ; `smtp` / `outbox` (dev, mémoire, sans réseau) / `disabled`. |
| Portée | Réinitialisation de mot de passe (§R2). Le jeton brut n'est **jamais journalisé** ni renvoyé dans la réponse API. |

- Sans configuration, le comportement reste inchangé (aucun envoi) : la
  fonctionnalité n'est **pas bloquante** pour le reste du développement.
- Vérification hors-ligne : `pytest backend/tests/test_mailer.py` +
  `test_auth_api.py::test_forgot_password_delivers_reset_link_to_outbox`.

---

## 7. Ce qui NE doit jamais être committé

- Toute valeur de clé, secret, jeton, URI avec identifiants, mot de passe.
- Les fichiers `.env` (déjà exclus). Le scan `scripts/check_secrets.py` doit
  rester vert avant chaque commit.

---

## 8. État des dépendances (résumé)

État vérifié en **Session 17** via `backend/scripts/verify_integrations.py`
(lecture seule, aucun secret affiché). Les **hôtes** sont joignables
(`--network`, code HTTP réel mesuré), mais **aucun accès n'est authentifié** :

| Service | Réseau joignable ? | Accès fourni/configuré ? | Blocage | Débloque |
| --- | --- | --- | --- | --- |
| MongoDB Atlas | ✅ (`cloud.mongodb.com` : 200) | non | `blocked_config` (MONGODB_URI absent) | validation backend live, `--apply` index |
| Backblaze B2 | ✅ (`api.backblazeb2.com` : 401) | non | `blocked_config` (endpoint/région/clés) | upload/serving média réel |
| Pinterest | ✅ (API : 401) | non (live) | `limited` (métadonnées seules) | récupération métadonnées média |
| Fournisseur IA | ✅ (`/models` : 200) | non (crédits) | `blocked_config` (clé absente) | fonctionnalités IA génératives réelles |
| E-mails (SMTP) | ⬜ (aucun hôte fourni) | non | `disabled` (aucun envoi) — **non bloquant** | envoi réel du lien de réinitialisation de mot de passe |

**Checklist d'autorisation propriétaire** (aucun secret en chat ni dans le dépôt) —
à cocher pour lever chaque blocage :

| # | Service | Action à autoriser | Où |
| --- | --- | --- | --- |
| 1 | MongoDB Atlas | Créer un utilisateur applicatif `readWrite` sur `sport_energy` + autoriser l'IP d'exécution (ou Private Endpoint) | Atlas → Database Access / Network Access |
| 2 | MongoDB Atlas | Fournir `MONGODB_URI` / `MONGODB_DB` via variables d'environnement serveur | `server/.env` (hors dépôt) |
| 3 | Backblaze B2 | Créer une Application Key **limitée au bucket média** (lecture + écriture distinctes) | B2 → Application Keys |
| 4 | Backblaze B2 | Fournir `MEDIA_S3_ENDPOINT_URL`/`MEDIA_S3_REGION`/`MEDIA_S3_BUCKET`/clés (lecture, écriture) | variables d'environnement serveur |
| 5 | Fournisseur IA | Fournir `OPENROUTER_API_KEY` (crédit actif) + modèle autorisé | variables d'environnement serveur |
| 6 | Pinterest | Fournir un Jeton OAuth **portée lecture métadonnées épingles uniquement** | hors dépôt |
| 7 | E-mails (SMTP) | Fournir `SMTP_HOST`/`SMTP_PORT`/`SMTP_USER`/`SMTP_PASSWORD`/`SMTP_FROM` + `APP_BASE_URL` (facultatif, non bloquant) | variables d'environnement serveur |
| 8 | Tous | Après fourniture : relancer `verify_integrations.py --network` puis `--probe` | poste propriétaire / CI |

Preuve de non-régression : `python -m pytest backend/tests -q`
(`SPORT_ENERGY_TEST_MODE=mock`) → **157 passed, 22 skipped, 0 failed**.
