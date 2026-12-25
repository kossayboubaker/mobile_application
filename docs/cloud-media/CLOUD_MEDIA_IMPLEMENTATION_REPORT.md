# Sport Energy — Cloud Video Library Implementation Report

Date: 2026-12-25
Branch: `feature/cloud-video-library`
Scope: Backblaze B2 + MongoDB + FastAPI + Flutter cloud exercise video library.

This report describes what is actually present in the repository and what was tested.
It distinguishes Implemented / Tested / Partially implemented / Blocked / Pending user authorization.
Existing documents in `docs/cloud-media/` are preserved unchanged.

## 1. Overall status

| Area | Status | Notes |
|---|---|---|
| Phase A — Backblaze B2 account setup (bucket, caps, restricted keys) | **Blocked** | Browser console session expired and redirected to sign-in. No bucket, cap, or key was created. No payment details added. Master Application Key secret never read. |
| Phase B — FastAPI B2 storage service | **Implemented** | Tested with a fake S3 client only (no real B2 call). |
| Phase C — MongoDB catalog, rights gate, indexes, audit | **Implemented** | Tested with `mongomock` because MongoDB Atlas is unreachable locally. |
| Phase D — 406-Pin metadata-only import and admin rights workflow | **Implemented** | Dry-run/apply behavior and exact 406/279/127 counts tested in isolation; no Pinterest media downloaded. |
| Phase E — FastAPI `/api/media/*` + `/api/admin/media/*` | **Implemented** | Tested end to end with fake S3/auth and mongomock (15 routes). |
| Phase F — Flutter cloud catalog, secure playback, cache, offline policy | **Implemented** | Widget/service/model tests passing; physical Infinix HOT 20 not tested. |
| Phase G — Controlled migration pipeline and CLI | **Implemented** | CLI compiles, help and error paths validated; real upload not run against B2. |
| Phase H — Admin media dashboard | **Implemented** | Flutter analyze/test only; not exercised on a device with live admin data. |
| Phase I — Automated tests | **Partially implemented** | Backend media API 10 tests pass in isolation; Flutter full suite 191 tests pass; device and real-B2 integration tests not run. |
| Phase J — Documentation | **Done** | This report and `CLOUD_MEDIA_FINAL_STATUS_REPORT.md` added alongside preserved docs. |
| Real Backblaze integration (upload/stream/offline against live B2) | **Blocked** | Depends on Phase A manual re-authentication and key creation. |
| Real Pinterest media migration | **Blocked** | All 406 inventory items remain metadata-only: 279 `permission_required`, 127 `pending_verification`, 0 authorized. |

## 2. Phase A — Backblaze B2 setup status

Prior audit result (preserved in existing reports): the B2 account is active with 2FA and verified email, no payment method, 0 buckets, 0 restricted keys, and a Master Application Key whose secret was never accessed. Monthly caps were prepared conceptually but not applied during this implementation because the browser session was no longer authenticated (`user_signin.htm` redirect).

No B2 bucket, cap, key or upload was created or modified by this work.
No payment details were added.
The Master Application Key secret and key ID were never read or written to any file, log, or document.

### Required manual steps (user authorization required)

1. Open the Backblaze B2 console and sign in manually.
2. Re-check Caps & Alerts and confirm daily caps at $0.00 (or the approved amount). Alerts are notifications, not hard blocks; only zero caps prevent spend, and Class D transactions are not cappable. Verify the cap state before enabling the application.
3. Create the private bucket `sport-energy-media` (no public bucket access).
4. Create restricted Application Keys scoped to this bucket and prefix `media/`:
   - Read key: `listFiles`, `readFiles` (read-only).
   - Write key: `listFiles`, `readFiles`, `writeFiles`, `deleteFiles` (used by admin upload, rollback and optional purge).
   - Do not use the Master Application Key in the application.
5. Put values only in `server/.env` (never in Git, MongoDB, Flutter or logs). Variable names are documented in `server/.env.example`:
   `MEDIA_STORAGE_ENABLED`, `MEDIA_UPLOAD_ENABLED`, `MEDIA_STORAGE_PROVIDER`, `MEDIA_S3_ENDPOINT_URL`, `MEDIA_S3_REGION`, `MEDIA_S3_BUCKET`, `MEDIA_S3_READ_KEY_ID`, `MEDIA_S3_READ_APPLICATION_KEY`, `MEDIA_S3_WRITE_KEY_ID`, `MEDIA_S3_WRITE_APPLICATION_KEY`, `MEDIA_S3_CONNECT_TIMEOUT_SECONDS`, `MEDIA_S3_READ_TIMEOUT_SECONDS`, `MEDIA_S3_MAX_ATTEMPTS`, `MEDIA_STREAM_SIGNING_SECRET`, `MEDIA_PLAYBACK_URL_TTL_SECONDS`, `MEDIA_PLAYBACK_URL_MAX_TTL_SECONDS`, `MEDIA_UPLOAD_MAX_BYTES`, `MEDIA_MONTHLY_STORAGE_BUDGET_GB`, `MEDIA_MONTHLY_EGRESS_BUDGET_GB`, `MEDIA_EVENT_NOTIFICATIONS_ENABLED`, `MEDIA_PUBLIC_BASE_URL`.
6. Generate a long random value for `MEDIA_STREAM_SIGNING_SECRET` (or rely on the existing JWT secret derivation) and keep upload disabled until rights workflow is verified.
7. Run the safe smoke checks listed in section 10 before enabling uploads.

Defaults remain safe: `MEDIA_STORAGE_ENABLED=false`, `MEDIA_UPLOAD_ENABLED=false`, no credentials.

## 3. Phase B — FastAPI storage service

File: `backend/app/services/media_storage.py`

Implemented:
- `B2S3MediaStorage` using boto3 S3-compatible API against Backblaze B2.
- Separate read and write clients; no credential exposure in responses or logs. Error/redaction helper `redact_secret_text` masks signed parameters and bearer values.
- Key validation: only `media/` prefix is readable; writes are restricted to `media/exercises/`, `media/thumbnails/`, `media/originals/`. Path traversal, query characters and empty segments rejected.
- Key builder `build_object_keys`: `media/exercises/{category}/{exerciseId}/{assetId}/v{version}/video-720p.mp4` plus variants/thumbnail/source/metadata names.
- Object head, existence check, ranged get, streaming body iterator, upload with SHA-256 and duplicate verification, file upload, download-to-path, delete, SHA-256 computation.
- MIME and size validation: video must be an allowed MP4 MIME; thumbnails max 1 MB and image MIME; upload max from settings (default 100 MB).
- Error mapping: B2 cap codes and `cap_exceeded` map to `media_cap_reached` (503); missing object to `media_object_missing` (404); throttling/timeouts to `media_backend_unavailable` (503, retryable).
- No permanent URL or provider credential is ever returned by the service.

Testing: `backend/tests/test_media_api.py` uses `FakeS3Client`; no call to Backblaze. Real B2 connectivity is untested and blocked by Phase A.

## 4. Phase C — MongoDB catalog and rights gate

File: `backend/app/services/media_catalog_service.py`

Collections:
- `exercise_media`: one document per `mediaId`.
- `media_usage_monthly`: monthly storage/egress accounting keyed by `month`.
- `media_audit_log` (audit entries are also appended to record `auditHistory`).

Indexes created by `ensure_indexes()`:
- unique `mediaId` (`uniq_media_id`)
- query index on `productionApproved`, `rights.rightsStatus`, `updatedAt`
- admin filter index on `sourceType`, `rights.rightsStatus`
- unique `month` on `media_usage_monthly`

Record schema (main fields):
- Identity: `mediaId`, `exerciseId`, `assetId`, `version`, `title`, `description`, `category`, `difficulty`, `targetMuscles`, `equipment`, `mediaType`.
- `media`: provider `backblaze_b2`, bucket, `storageKey`, `thumbnailKey`, MIME, duration, size, resolution, codec, SHA-256, `streamingType=progressive_range`, upload/verification timestamps.
- `variants`: quality, storage key, MIME, resolution, size, bitrate, SHA-256.
- `thumbnail`: storage key, size, SHA-256, MIME.
- `rights`: source type/URL, creator, rights holder, rights status, permissions `downloadPermission`, `hostingPermission`, `distributionPermission`, `commercialPermission`, `offlineDownloadPermission`, `commercialRequired`, `authorizedUses`, `evidenceReference`, `evidenceNotes`, `verifiedAt`, `authorizationDate`, `expirationDate`, contact attempts, attribution, license fields.
- Workflow: `productionApproved`, approver, approval time, `sourceType`, Pinterest/source URLs, `retentionMode`, `downloadStatus`, `importStatus`, `validationStatus`, `migrationStatus`, `verificationHistory`, `sourceNotes`, `auditHistory`, timestamps.
- Secret-like fields are rejected by `ensure_no_secrets` (`password`, `secret`, `applicationKey`, `accessKeyId`, `masterKey`, etc.). No cloud credentials or passwords are stored in MongoDB.

Rights gate (`rights_gate_reason` / `can_play`):
- Playback/catalog visibility requires `productionApproved=true` AND `rightsStatus=authorized_for_reuse` AND download + hosting + distribution permissions AND commercial permission when `commercialRequired` (default true) AND complete authorized uses (`download`, `hosting`, `streaming`, `reuse`) when uses are provided AND non-empty `evidenceReference` AND parseable `verifiedAt` AND non-expired `expirationDate`.
- Revoking rights via admin workflow clears `productionApproved`.
- Approval requires stored variants and storage verification; approved media cannot be overwritten by an upload (409).
- `offlineDownloadPermission` defaults to `false` and is exposed publicly as `offlineDownloadAllowed` only on approved detail, manifest and playback responses.

Implemented operations: create, update, rights recording with contact attempts, approve/revoke, delete with optional object purge, admin listing/filtering, dashboard metrics, monthly egress accounting, storage/egress budget checks.

Testing: isolated via `mongomock`. Real Atlas connection failed locally with `TLSV1_ALERT_INTERNAL_ERROR` on shards, so live DB integration tests were not run.

## 5. Phase D — Pinterest inventory and admin rights workflow

Inventory file: `docs/cloud-media/PINTEREST_MIGRATION_INVENTORY.json` (preserved).

Implemented:
- `import_pinterest_inventory`: metadata-only import; validates exact totals 406 / 279 `permission_required` / 127 `pending_verification` / 0 authorized; `--dry-run` (default) reports `createdRecords=406` without writing; `--apply` writes metadata-only records; never downloads media.
- Mismatched inventory is rejected with `inventory_count_mismatch`.
- Admin workflow: record rights with evidence reference, verification/expiry dates, permission checkboxes (including offline), authorized uses, optional contact attempt history; approve/revoke; dashboard counters.
- No permission is fabricated for any Pin; saved Pins are not treated as permission.

Testing: exact counts and no-write dry-run verified in `test_pinterest_inventory_import_dry_run_reports_exact_counts`; mismatch rejection verified in `test_inventory_rejects_mismatched_counts`.

## 6. Phase E — FastAPI media API

Router: `backend/app/routers/media.py`, mounted under `/api` in `app/main.py`.

Public endpoints (JWT user required):
- `GET /api/media/exercises` — approved catalog, filters `category`, `difficulty`, `muscle`, `equipment`, `q`, pagination `limit`/`offset`.
- `GET /api/media/exercises/{identifier}` — approved detail (includes `offlineDownloadAllowed`).
- `GET /api/media/exercises/{identifier}/playback` — rights check, storage HEAD size/checksum check, budget check, short-lived opaque HMAC token URL; `Cache-Control: no-store`.
- `GET /api/media/exercises/{identifier}/thumbnail` — thumbnail proxy.
- `GET /api/media/cache/manifest` — versioned manifest for cache synchronization, includes variant SHA-256, thumbnail metadata and `offlineDownloadAllowed`; no storage keys.
- `GET|HEAD /api/media/stream/{token}` — opaque streaming proxy: verifies HMAC signature and expiry, re-checks user and rights, verifies storage object, supports HTTP Range and HEAD, expected stream token is bound to media id, variant, version, SHA-256 and user subject; returns 206/200/416/401/403/404/503 as appropriate, `Accept-Ranges: bytes`, `Cache-Control: no-store`, records egress.

Admin endpoints (`Administrator`/`Admin`/`Superuser`):
- `GET /api/admin/media/dashboard`
- `GET /api/admin/media` with filters (`q`, `category`, `creator`, `rightsStatus`, `mediaType`, `uploadStatus`, `verificationStatus`)
- `POST /api/admin/media`
- `POST /api/admin/media/import/pinterest` (`dryRun` flag)
- `PUT /api/admin/media/{identifier}`
- `DELETE /api/admin/media/{identifier}` (optional `purge`)
- `POST /api/admin/media/{identifier}/rights`
- `POST /api/admin/media/{identifier}/approve`
- `POST /api/admin/media/{identifier}/upload` (multipart video + optional thumbnail + quality; returns migration report including `record`)

Tokens (`backend/app/services/media_tokens.py`):
- Versioned `v1.<payload>.<signature>` token, HMAC-SHA256 using `MEDIA_STREAM_SIGNING_SECRET` or a domain-separated derivation of `JWT_SECRET`.
- Claims: version, mediaId, exerciseId, variant, version, sha256, subject, issued-at, expiry, nonce.
- TTL default 300 s, clamped 10–600 s. Tampered/expired tokens return 401 with `invalid_token` / `token_expired`.
- Range parser supports `bytes=start-end`, open-ended and suffix ranges; rejects multi-range, reversed, unsatisfiable and non-byte units (416 `range_not_satisfiable`).
- Token logs use a fingerprint, never the token or credentials.

Rate limits (`backend/app/ratelimit.py`):
- playback 120 req/60 s
- stream 600 req/60 s
- admin media 120 req/60 s
- Exceeded requests return 429 with `rate_limited`.

Error behavior: mapped through `ApiError` with stable codes (`media_rights_not_allowed`, `media_not_found`, `media_storage_mismatch`, `media_cap_reached`, etc.). Unauthorized catalog access returns 401; admin routes reject non-admin with 403.

Testing: `test_admin_and_playback_end_to_end` covers auth, create, rights, upload, approve, public list/detail, manifest, offline flag, playback, full stream, Range 206, HEAD, 416, tampered token, foreign-media token, revoke rights and blocked old token, duplicate hash; `test_tokens_sign_verify_tamper_and_expiry`, `test_range_parser_cases`, `test_storage_key_prefix_and_traversal_rejected`, `test_rights_gate_blocks_unauthorized_and_expired`, rate limit and cap mapping tests all pass.

## 7. Phase F — Flutter cloud catalog, playback, cache and offline policy

Files:
- `lib/models/media_models.dart`: catalog item, playback response, manifest, admin record, dashboard stats, variants.
- `lib/services/media_playback_service.dart`: API client using existing `MongoApiService` base URL/auth/refresh; opaque stream URL resolution; public catalog/detail/playback/thumbnail/manifest; admin dashboard/list/create/update/rights/approve/import/upload. Contains no Backblaze or other cloud credentials.
- `lib/services/media_cache_service.dart`: intelligent local cache.
- `lib/services/connectivity_service.dart`: existing `isOnline` preserved; added connection kinds (`offline`, `mobile`, `wifi`, `ethernet`), `isUnmetered`, `isMobile`, `isOffline` and listener updates.
- `lib/widgets/common/video_player_widget.dart`: existing player extended additively with optional `localFilePath`, `resumeKey`, `onRetry`, `onSavePosition`, `initialResumePosition`. Existing network playback behavior preserved. It remains the single player implementation.
- `lib/widgets/media/cloud_video_player.dart`: wraps the existing player for cloud playback; resolves verified offline file first, else requests short-lived playback URL; displays streaming / partial-cache / offline state; download button only when license allows and connection is unmetered; download progress, delete cache, offline/license-revoked notices; saves resume position.
- `lib/pages/media/cloud_media_library_page.dart`: public approved catalog with search, pull-to-refresh, cached thumbnails, detail page; no admin controls.
- `lib/pages/workout/exercice_detail_page.dart`: uses cloud approved media when available and falls back to the existing local `exercise.videoUrl` player; Computer Vision functionality untouched.
- `lib/pages/workout/exercice_library_page.dart`: app bar entry to `CloudMediaLibraryPage`.

Cache policy (`MediaCacheService`):
- Root: temporary directory `/sport_energy_media` with `media/`, `thumbnails/`, `index.json`, `thumbnails.json`, `resume.json`.
- Video budget default 500 MB; thumbnail budget default 50 MB (separate).
- Cleanup triggers at 80% usage and evicts LRU entries down to 70%.
- Offline-complete entries are pinned and never evicted; protected keys can be excluded during a session.
- Versioned cache keys: `${mediaId}:v${version}:${quality}`; file names are SHA-256 of the cache key.
- SHA-256 and size verification on file access; corrupted files are deleted with `cache_integrity_error`.
- Temporary/partial files cleaned; old versions pruned; atomic index persistence; orphan files removed.
- Resume positions saved per media key.
- Thumbnails use a separate LRU cache and budget.
- No automatic mobile prefetch. `prefetchAllowed` requires user-enabled Wi-Fi prefetch and unmetered connection. `prefetchOnWifi` performs nothing unless both conditions hold.
- Offline download requires `offlineDownloadAllowed` from the server, unmetered connection (Wi-Fi-only by default), valid unexpired playback URL, `Range` resume on `.part` files, connection-switch detection, SHA-256 verification before atomic rename, and records full-offline entries. Failures preserve partial progress when possible. 401/403 map to `playback_not_allowed`.
- Wire rules confirmed: streaming/partial/offline distinction, license-revoked residual cache messaging.

Testing: `test/services/media_cache_service_test.dart` — 21 tests covering budgets, versioned keys, SHA save/verify, corrupted file detection, orphan cleanup, LRU 80/70 eviction, pinned/protected entries, old-version pruning, thumbnail LRU, clearTemporary, resume persistence, offline license refusal, mobile refusal, Range resume with SHA verification via `MockClient`, failed 403 preserving partial, expired token refusal, Wi-Fi prefetch opt-in, connectivity classification and model parsing.

Limitations:
- Physical Infinix HOT 20 not tested in this session; network/URL configuration remains via `--dart-define=MONGO_API_URL=...` as before.
- No file-picker package was added; admin upload dialog accepts a local file path manually.
- Real streaming from Backblaze B2 is untested because no bucket/key exists yet.

## 8. Phase G — Migration pipeline and CLI

Files: `backend/app/services/media_migration.py`, `backend/scripts/media_migration_cli.py`.

CLI commands:
- `python scripts/media_migration_cli.py import-pinterest --dry-run` (default) — validates inventory and reports counts, no writes.
- `python scripts/media_migration_cli.py import-pinterest --apply` — writes metadata-only records.
- `python scripts/media_migration_cli.py upload-authorized --file <mp4> --metadata <json> --rights <json> [--thumbnail <img>] [--dry-run]` — validates rights, MIME, size, SHA-256, duplicates, budget, probes video, generates thumbnail if possible, uploads, creates/updates record, rolls back uploaded objects if catalog write fails.
- `--apply` and `--dry-run` are mutually exclusive (parser error).
- CLI never downloads Pinterest media, never accepts cloud credentials on the command line, and prints safe JSON errors with exit code 1.

Pipeline guarantees:
- Rights gate must pass before any upload; unauthorized, expired, incomplete or unverified rights are rejected.
- Upload report includes `mediaId`, counts, duplicate/uploaded flags, storage consumed, remaining capacity, `sha256`, and `record` on success.
- Admin upload route reuses `upload_for_record`, which rejects approved or unauthorized records and delegates to `upload_authorized_file`.

Testing: `python -m py_compile`, `--help`, and missing-file error JSON exit 1 verified. No real video was uploaded to Backblaze.

## 9. Phase H — Flutter admin dashboard

File: `lib/pages/admin/admin_media_page.dart`
Routes: `AppRoutes.adminMedia = '/admin/media'` in `lib/routes/app_routes.dart`; `RouteGuard.admin(child: AdminMediaPage())` in `lib/main.dart`; dashboard tile “Médias cloud” in `lib/pages/admin/admin_dashboard_page.dart`.

Features:
- Metrics: total, authorized, approved, pending verification, permission required, rejected, uploaded, migration failures, storage used/budget, monthly egress, category distribution.
- Local cache statistics card.
- Search + rights filter chips + filter modal (category, creator, upload status, verification status).
- Record list with badges, rights gate reason, contact attempt count.
- Rights sheet: edit status, evidence reference, verified/expiry dates, permission checkboxes (download, hosting, distribution, commercial, commercial required, offline), authorized uses, optional contact attempt; calls admin rights endpoint.
- Approve/revoke action.
- Upload dialog: local MP4 path, optional thumbnail path, quality; sends multipart upload through API client.
- Overflow actions: Pinterest import dry-run preview and refresh.
- Regular users never see admin controls; route guarded.

Testing: compiled and covered by `flutter analyze` (0 issues) and full widget/service test suite (191 passed). Not manually tested on a device with live backend data.

## 10. Phase I — Test results and commands

Commands executed on 2026-12-25 (Windows, from repository root unless noted):

```bash
cd backend
python -m pytest tests/test_media_api.py -q
# 10 passed, 3 warnings (Starlette multipart deprecation, mongomock pkg_resources warnings)

python -m py_compile app/services/media_catalog_service.py app/routers/media.py app/services/media_storage.py app/services/media_tokens.py app/services/media_migration.py scripts/media_migration_cli.py
python scripts/media_migration_cli.py --help
```

Flutter checks (from repository root):

```bash
flutter analyze
# No issues found!

flutter test
# All tests passed (191 tests), including 21 media cache/model tests.
```

Not run / blocked:
- Real MongoDB Atlas integration tests: Atlas shard connection failed locally with `TLSV1_ALERT_INTERNAL_ERROR`. `mongomock==4.1.2` was used locally for backend isolation and is not a project requirement.
- Real Backblaze B2 upload/stream/thumbnail/cap behavior: blocked by Phase A.
- Physical Android device (Infinix HOT 20) manual playback/offline/cache test: not run.
- No destructive tests were run against any production data.

## 11. Rights and security checklist

| Check | Status |
|---|---|
| No Pinterest mass download / no third-party downloader | Verified in code/CLI/tests (metadata-only import) |
| No login/DRM/protection bypass | No such functionality implemented |
| Saved Pin never treated as permission | Inventory defaults to pending/permission required; no fabricated permissions |
| Unauthorized media never gets playable cloud URL | `can_play` / rights gate enforced on catalog, detail, playback, stream and manifest; tested |
| Rights revocation blocks existing tokens | Re-checked on stream; tested |
| Master Application Key secret never read/exposed | Preserved from audit; no key ID/secret written to repo or docs |
| No secrets in Git / MongoDB / logs / Flutter | `ensure_no_secrets`, redaction helper, safe errors; env vars only in `server/.env.example` names |
| Opaque player URLs only | HMAC short-lived token proxy; Flutter receives no B2 credentials |
| Storage key prefix/traversal protection | Tested |
| Cap/egress enforcement | Budget checks and B2 cap error mapping implemented; real caps still Blocked pending Phase A |
| Offline download requires explicit license permission | Enforced backend flag + Flutter download guard + tests |
| Admin-only controls | RouteGuard + backend role dependency; tested 403/401 |
| Existing local playback preserved | Fallback to `exercise.videoUrl` remains; player extended additively |
| Computer Vision functionality not modified | True (separate existing changes untouched) |

## 12. Cost and operational limitations

- Estimated budget defaults: 8 GB monthly storage and 10 GB monthly egress; configurable via env. Actual provider caps are not active until Phase A completes.
- Backblaze B2 alerts are notifications; zero caps are the primary hard stop. Class D transactions are not cappable. B2 cap enforcement propagates up to ~10 minutes.
- Playback token TTL is short (default 5 min, max 10 min). Cache manifest exists for version/size/checksum sync; the Flutter library currently loads on demand and does not prefetch on mobile.
- Backend media tests use in-memory fakes; they prove contract logic, not live provider I/O.
- The admin upload UI uses a manual local path field because no new picker dependency was introduced.
