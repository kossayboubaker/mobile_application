# État des intégrations — Sport Energy

> Vue synthétique et vérifiable des intégrations (Flutter ↔ FastAPI ↔ services
> cloud). À maintenir à jour à chaque session. Aucune valeur de secret ici.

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
| Mode test hors-ligne | ✅ | `SPORT_ENERGY_TEST_MODE=mock` (mongomock) — 61 passés / 22 ignorés |
| Index chemins chauds | 🟡 déclarés | `backend/app/indexes.py` + CLI (`--dry-run`/`--apply`) ; `--apply` non exécuté |
| Validation live | ⛔ bloqué | Atlas injoignable (handshake TLS) |

## 3. Backblaze B2 (média)

| Aspect | État | Preuve |
| --- | --- | --- |
| Architecture & audits | ✅ | `docs/cloud-media/BACKBLAZE_*`, `CLOUD_MEDIA_ARCHITECTURE.md` |
| Câblage live (upload/serving) | ⛔ non fourni | identifiants B2 absents (voir `EXTERNAL_SERVICES_CONFIGURATION.md`) |

## 4. Pinterest (métadonnées)

| Aspect | État | Preuve |
| --- | --- | --- |
| Inventaire de migration | ✅ | `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` |
| Droits / licences | ✅ documenté | `MEDIA_RIGHTS_VERIFICATION_REPORT.md` |
| Récupération live métadonnées | ⛔ non fourni | identifiants Pinterest absents |

## 5. Fournisseur IA

| Aspect | État | Preuve |
| --- | --- | --- |
| Endpoints IA | 🟡 partiel | `/ai/*` encore sur Express (`server/`), non migré vers FastAPI |
| Repli déterministe | ✅ | fonctionnalités IA en repli local |
| Accès réel | ⛔ non fourni | crédits/clé absents |

---

## Légende
✅ fait/vérifié · 🟡 partiel · ⛔ bloqué (externe) · ⬜ non démarré

## Renvois
- Accès à fournir : `docs/EXTERNAL_SERVICES_CONFIGURATION.md`.
- Suivi de session : `docs/AI_AUTOMATION_LOG.md`, `AI_AUTOMATION_REPORT.md`.
