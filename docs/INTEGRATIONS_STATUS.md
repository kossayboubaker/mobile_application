# État des intégrations — Sport Energy

> Vue synthétique et vérifiable des intégrations (Flutter ↔ FastAPI ↔ services
> cloud). À maintenir à jour à chaque session. Aucune valeur de secret ici.

## 0. Vérification automatisée (lecture seule)

Outil dédié (créé en Session 15) :
`python backend/scripts/verify_integrations.py [--probe]`

- Sans `--probe` : contrôle **configuration seule** (présence des variables, par
  **nom** — jamais de valeur).
- Avec `--probe` : ajoute des sondes **lecture seule** uniquement pour les
  services configurés (MongoDB `ping`, B2 `HeadObject` sentinelle, IA `GET /models`).

**Résultat mesuré (Session 15, sandbox)** — `ok=false` :

| Service | `configured` | `status` |
| --- | --- | --- |
| MongoDB Atlas | non | `blocked_config` (MONGODB_URI absent) |
| Backblaze B2 | non | `blocked_config` (endpoint/région/clés absents) |
| Fournisseur IA | non | `blocked_config` (OPENROUTER_API_KEY absent) |
| Pinterest | non (live) | `limited` (métadonnées seules ; inventaire local présent) |

---

## 1. Flutter ↔ FastAPI

| Aspect | État | Preuve |
| --- | --- | --- |
| URL de base configurable | ✅ | `--dart-define=MONGO_API_URL`, `lib/services/mongo_api_service.dart` |
| Auth (JWT + refresh) | ✅ | `MongoApiService` (refresh 401 auto), `TokenStorage` |
| Moteur de programme adaptatif | ✅ | `/api/athlete/program/*` + écrans Flutter (Session 05) |

## 2. MongoDB (Atlas)

| Aspect | État | Preuve |
| --- | --- | --- |
| Couche d'accès | ✅ | `backend/app/db.py` (PyMongo) |
| Mode test hors-ligne | ✅ | `SPORT_ENERGY_TEST_MODE=mock` (mongomock) — 120 passés / 22 ignorés |
| Index chemins chauds | ✅ déclarés | `backend/app/indexes.py` + CLI (`--dry-run`/`--apply`) ; `--apply` non exécuté |
| Réseau (egress) joignable | ✅ | hôte Atlas joignable via proxy egress (contrôle HTTP) |
| Validation live | ⛔ bloqué | `MONGODB_URI` absent de `server/.env` → `blocked_config` (cf. §0 et `MONGODB_CONNECTIVITY_DIAGNOSIS.md`) |

## 3. Backblaze B2 (média)

| Aspect | État | Preuve |
| --- | --- | --- |
| Architecture & audits | ✅ | `docs/cloud-media/BACKBLAZE_*`, `CLOUD_MEDIA_ARCHITECTURE.md` |
| Couche S3-compatible | ✅ | `backend/app/services/media_storage.py` (désactivée par défaut) |
| Réseau (egress) joignable | ✅ | `s3.<region>.backblazeb2.com` et `api.backblazeb2.com` joignables (401/403 = auth requise) |
| Câblage live (upload/serving) | ⛔ bloqué | `blocked_config` : endpoint/région/clés B2 absents (cf. `EXTERNAL_SERVICES_CONFIGURATION.md`) |

## 4. Pinterest (métadonnées)

| Aspect | État | Preuve |
| --- | --- | --- |
| Inventaire de migration | ✅ | `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` (406 : 279 `permission_required`, 127 `pending_verification`, 0 autorisé) |
| Droits / licences | ✅ documenté | `MEDIA_RIGHTS_VERIFICATION_REPORT.md` |
| Modes d'intégration autorisés | ✅ | métadonnées seules + dry-run (`POST /api/admin/media/import/pinterest`, `dry_run` par défaut) — aucune vidéo téléchargée/téléversée sans autorisation |
| Récupération live métadonnées | ⛔ non fourni | aucun jeton OAuth → `limited` (pas d'accès compte live) |

## 5. Fournisseur IA

| Aspect | État | Preuve |
| --- | --- | --- |
| Endpoints IA | ✅ | migrés vers FastAPI : `POST /api/ai/calories`, `POST /api/ai/ask`, `POST /api/ai/meal-analysis` (Express `server/` conservé en secours) |
| Quotas IA | ✅ | journalier par utilisateur (`ai_usage`) + repli par IP ; `429`/`Retry-After` |
| Repli déterministe | ✅ | fonctionnalités IA en repli local (`AiProviderError` → réponse locale sourcée) ; vision repas → `503` explicite sans clé |
| Réseau (egress) joignable | ✅ | `openrouter.ai/api/v1/models` répond `HTTP 200` |
| Accès réel | ⛔ bloqué | `blocked_config` : `OPENROUTER_API_KEY` absent (crédits/clé non fournis) |

---

## Légende
✅ fait/vérifié · 🟡 partiel · ⛔ bloqué (externe) · ⬜ non démarré

## Renvois
- Accès à fournir : `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.
- Vérificateur lecture seule : `backend/scripts/verify_integrations.py`.
- Suivi de session : `docs/AI_AUTOMATION_LOG.md`, `AI_AUTOMATION_REPORT.md`.
