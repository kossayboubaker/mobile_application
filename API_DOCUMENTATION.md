# API Documentation — Sport Energy (FastAPI)

> Source : code réel de `backend/app/routers/*`. Généré à partir des décorateurs
> de routes. Préfixe global `/api` (plus un alias santé `/api/v1`). Schéma
> interactif : `GET /api/v1/docs` (OpenAPI : `/api/v1/openapi.json`).

---

## 1. Conventions

| Élément | Valeur |
| --- | --- |
| URL de base | `http://<host>:8000/api` (FastAPI) — Express de secours `:3000` |
| Authentification | En-tête `Authorization: Bearer <accessToken>` (JWT HS256) |
| Corps de requête | JSON |
| Enveloppe de succès | Objet JSON direct (helper `ok(...)`) |
| Enveloppe d'erreur | `{"error": "<message>"}` |
| Taille max du corps | `MAX_BODY_BYTES` (`backend/app/serialization.py`) → `413` au-delà |
| CORS | Origines via `CORS_ORIGINS` (`config.py`) |

### Codes HTTP utilisés

| Code | Signification |
| --- | --- |
| 200 | Succès |
| 201 | Ressource créée (ex. `POST /auth/register`) |
| 400 | Entrée invalide (validation) |
| 401 | Authentification requise / jeton invalide |
| 403 | Rôle insuffisant / compte désactivé |
| 404 | Ressource introuvable |
| 409 | Conflit (ex. e-mail déjà utilisé) |
| 413 | Charge utile trop volumineuse |
| 429 | Limite de débit dépassée (`Retry-After`) |
| 502 / 504 | Service de secours indisponible / timeout (proxy) |
| 503 | Dépendance indisponible (ex. base) |

### Légende « Accès »

- **public** : aucune authentification requise.
- **auth** : `require_user` (utilisateur authentifié actif).
- **admin** : `require_roles("Administrator", "Admin", "Superuser")`.

### Limiteurs de débit (`backend/app/ratelimit.py`, par IP)

| Limiteur | Fenêtre | Limite |
| --- | --- | --- |
| `login_rate_limit` | 60 s | 10 |
| `register_rate_limit` | 3600 s | 30 |
| `password_reset_rate_limit` | 60 s | 5 |
| `session_rate_limit` | 60 s | 60 |
| `directory_rate_limit` | 60 s | 120 |
| `ai_rate_limit` | 60 s | 30 |
| `media_playback_rate_limit` | 60 s | 120 |
| `media_stream_rate_limit` | 60 s | 600 |
| `media_admin_rate_limit` | 60 s | 120 |

---

## 2. Santé

| Méthode | Chemin | Accès | Description |
| --- | --- | --- | --- |
| GET | `/api/health` | public | Vérifie la connexion base + comptages collections + IA/ML. En cas d'échec : `503` avec `ok=false`, `dbConnected=false`, `uriConfigured`, `detail`, `hint` (aucune fuite de secret). |
| GET | `/api/v1/health` | public | Alias du socle initial. |

---

## 3. Authentification (`auth.py`)

| Méthode | Chemin | Accès | Limiteur | Description |
| --- | --- | --- | --- | --- |
| POST | `/api/auth/register` | public | register | Crée un compte (rôle par défaut `Athlete` ; `Coach`/`Nutritionniste` auto-déclarables). `201`. |
| POST | `/api/auth/login` | public | login | Authentifie et renvoie une session (access + refresh). |
| GET | `/api/auth/me` | auth | — | Informations de l'utilisateur connecté. |
| POST | `/api/auth/refresh` | public (refresh token) | session | Rotation du refresh token opaque. |
| POST | `/api/auth/logout` | public (refresh token) | session | Révoque le refresh token courant. |
| POST | `/api/auth/logout-all` | auth | session | Révoque toutes les sessions de l'utilisateur. |
| POST | `/api/auth/update-password` | auth | — | Change le mot de passe (révoque toutes les sessions). |
| POST | `/api/auth/forgot-password` | public | password_reset | Demande de réinitialisation (réponse neutre). |
| POST | `/api/auth/reset-password` | public | password_reset | Réinitialise via jeton (usage unique, 30 min). |

**Contrats de validation** : mot de passe ≥ 8 caractères ; e-mail validé par
`EMAIL_RE` ; message d'erreur générique pour login (`401`).

---

## 4. Utilisateurs (`users.py`)

| Méthode | Chemin | Accès | Limiteur | Description |
| --- | --- | --- | --- | --- |
| GET | `/api/users/directory` | auth | directory | Annuaire des utilisateurs actifs (filtrable par rôle). |
| GET | `/api/users` | admin | — | Liste tous les utilisateurs. |
| POST | `/api/users` | admin | — | Crée un utilisateur. |
| PATCH | `/api/users/{user_id}/role` | admin | — | Change le rôle d'un utilisateur. |
| PATCH | `/api/users/{user_id}/status` | admin | — | Active/désactive un utilisateur. |
| DELETE | `/api/users/{user_id}` | admin | — | Supprime un utilisateur. |

---

## 5. Catalogue (`catalog.py`)

| Méthode | Chemin | Accès | Description |
| --- | --- | --- | --- |
| GET | `/api/exercises` | public | Liste d'exercices (filtres : `q`, `category`, `equipment`, `difficulty`, `muscle`). |
| GET | `/api/exercises/{exercise_id}` | public | Détail d'un exercice. |
| GET | `/api/videos` | public | Vidéos du catalogue (filtres : `exerciseId`, `split`, `primary`, `mapped`). |
| GET | `/api/feature-content` | public | Contenus mis en avant par fonctionnalité. |
| GET | `/api/foods` | public | Aliments CIQUAL. |

---

## 6. Données santé (`health_data.py`)

| Méthode | Chemin | Accès | Description |
| --- | --- | --- | --- |
| POST | `/api/sessions` | auth | Crée/met à jour une séance (upsert). |
| GET | `/api/sessions` | auth | Liste les séances de l'utilisateur. |
| POST | `/api/meals` | auth | Enregistre un repas. |
| GET | `/api/meals` | auth | Liste les repas de l'utilisateur. |
| POST | `/api/water` | auth | Enregistre l'hydratation (par date). |
| GET | `/api/water` | auth | Hydratation pour une date. |

---

## 7. Athlète (`athlete_*.py`) — modules FastAPI-only

### 7.1 Profil (`athlete_profile.py`)

| Méthode | Chemin | Accès |
| --- | --- | --- |
| GET | `/api/athlete/profile` | auth |
| PUT | `/api/athlete/profile` | auth |
| PATCH | `/api/athlete/profile` | auth |
| GET | `/api/athlete/profiles/{target_user_id}` | auth |

### 7.2 Mesures (`athlete_measurements.py`)

| Méthode | Chemin | Accès |
| --- | --- | --- |
| POST | `/api/athlete/measurements` | auth |
| POST | `/api/athlete/measurements/batch` | auth |
| GET | `/api/athlete/measurements` | auth |
| GET | `/api/athlete/measurements/latest` | auth |
| GET | `/api/athlete/measurements/series` | auth |
| DELETE | `/api/athlete/measurements/{measurement_id}` | auth |

### 7.3 Objectifs (`athlete_goals.py`)

| Méthode | Chemin | Accès |
| --- | --- | --- |
| GET | `/api/athlete/goals` | auth |
| POST | `/api/athlete/goals` | auth |
| GET | `/api/athlete/goals/{goal_id}` | auth |
| PATCH | `/api/athlete/goals/{goal_id}` | auth |
| POST | `/api/athlete/goals/{goal_id}/progress` | auth |
| POST | `/api/athlete/goals/{goal_id}/cancel` | auth |

### 7.4 Activité & classification (`athlete_classification.py`)

| Méthode | Chemin | Accès |
| --- | --- | --- |
| GET | `/api/athlete/activity` | auth |
| POST | `/api/athlete/activity` | auth |
| GET | `/api/athlete/activity/summary` | auth |
| POST | `/api/athlete/classification/evaluate` | auth |
| GET | `/api/athlete/classification/current` | auth |
| GET | `/api/athlete/classification/history` | auth |
| GET | `/api/athlete/ai/capabilities` | auth |

### 7.5 Programme adaptatif (`athlete_programs.py`)

| Méthode | Chemin | Accès | Description |
| --- | --- | --- | --- |
| POST | `/api/athlete/program/generate` | auth | Génère un aperçu de programme (non persisté). |
| POST | `/api/athlete/program/activate` | auth | Active et versionne un programme. |
| GET | `/api/athlete/program/current` | auth | Programme actif. |
| GET | `/api/athlete/program/history` | auth | Versions historiques. |
| GET | `/api/athlete/program/adaptation` | auth | Adaptation sur N semaines. |
| GET | `/api/athlete/program/{version_id}` | auth | Version spécifique. |

### 7.6 Analytique (`athlete_analytics.py`)

| Méthode | Chemin | Accès |
| --- | --- | --- |
| GET | `/api/athlete/analytics` | auth |
| GET | `/api/athlete/analytics/export.csv` | auth |

### 7.7 Computer Vision & anatomie 3D (`athlete_cv.py`)

| Méthode | Chemin | Accès |
| --- | --- | --- |
| GET | `/api/athlete/cv/exercises` | auth |
| GET | `/api/athlete/cv/anatomy` | auth |
| GET | `/api/athlete/cv/anatomy/{exercise_id}` | auth |
| POST | `/api/athlete/cv/analyze` | auth |
| POST | `/api/athlete/cv/analyze-video` | auth (≤ 25 Mo) |
| GET | `/api/athlete/cv/sessions` | auth |
| POST | `/api/athlete/cv/sessions` | auth |
| GET | `/api/athlete/cv/sessions/{session_id}` | auth |
| DELETE | `/api/athlete/cv/sessions/{session_id}` | auth |
| GET | `/api/athlete/cv/analytics` | auth |

---

## 8. Publications (flux social) (`publications.py`)

Migration additive depuis Express (`server/src/routes.js`) ; contrat HTTP identique.

| Méthode | Chemin | Accès | Description |
| --- | --- | --- | --- |
| GET | `/api/publications` | public (user optionnel) | Liste paginée (`limit` ≤ 100, défaut 30 ; `offset`) ; filtres `authorId`, `q` (contenu, insensible à la casse). |
| POST | `/api/publications` | auth | Création : `content` (1–2000 car.), `imageUrl` (HTTPS, ≤ 1000 car.), `tags` (≤ 5, `#` retiré), `workoutId` optionnel. |
| POST | `/api/publications/{id}/like` | auth | Bascule le like du lecteur ; réponse `{liked, likesCount}`. |
| GET | `/api/publications/{id}/comments` | public | Commentaires triés par date croissante (≤ 100). |
| POST | `/api/publications/{id}/comments` | auth | Ajout d'un commentaire (`text` 1–500 car.). |
| DELETE | `/api/publications/{id}` | auth (auteur ou admin) | Supprime la publication et ses commentaires ; `403` sinon. |

**Notes** :
- `id` invalide (`ObjectId.isValid` faux) → `400 {"error": "Identifiant invalide."}` ;
  publication absente → `404`.
- Chaque publication sérialisée expose `likedByMe`, `commentsCount`, `createdAt`
  (ISO-8601) et `canDelete` (auteur ou admin).

---

## 9. IA & nutrition (`ai.py`)

| Méthode | Chemin | Accès | Limiteur | Description |
| --- | --- | --- | --- | --- |
| POST | `/api/ai/calories` | public (user optionnel) | ai + quota | Calcul calorique déterministe (CIQUAL 2025). |
| POST | `/api/ai/ask` | public (user optionnel) | ai + quota | RAG catalogue + CIQUAL ; fournisseur OpenRouter optionnel, repli déterministe. |
| POST | `/api/ai/meal-analysis` | public (user optionnel) | ai + quota | Vision repas : identifie les aliments d'une photo (`imageDataUrl` = data URL) via OpenRouter vision ; `503` si clé absente, aucune valeur calorique. |
| POST | `/api/nutrition/search` | public | ai | Recherche CIQUAL (`source=ciqual`) ou Open Food Facts (`source=openfoodfacts` + `barcode`). |
| GET | `/api/nutrition/barcode/{barcode}` | public | ai | Recherche par code-barres (Open Food Facts v2, 8–14 chiffres). |

**Notes** :
- `/ai/*` applique le **quota journalier** par utilisateur authentifié (repli par
  IP pour les appels anonymes) ; dépassement → `429` (+ `Retry-After`).
- `/nutrition/*` est déterministe et n'applique que le limiteur de débit
  (contrat identique à Express).
- Erreurs Open Food Facts : `400` (format), `502` (fournisseur indisponible) ;
  produit absent → `{"food": null}`.

---

## 10. Médias (`media.py`)

### 10.1 Catalogue & lecture (routeur utilisateur)

| Méthode | Chemin | Accès | Limiteur |
| --- | --- | --- | --- |
| GET | `/api/media/exercises` | auth | — |
| GET | `/api/media/exercises/{identifier}` | auth | — |
| GET | `/api/media/exercises/{identifier}/playback` | auth | playback |
| GET | `/api/media/exercises/{identifier}/thumbnail` | auth | playback |
| GET | `/api/media/cache/manifest` | auth | — |
| GET/HEAD | `/api/media/stream/{token}` | public (token signé) | stream |

### 10.2 Administration média (routeur admin)

| Méthode | Chemin | Accès | Limiteur |
| --- | --- | --- | --- |
| GET | `/api/admin/media/dashboard` | admin | media_admin |
| GET | `/api/admin/media` | admin | media_admin |
| POST | `/api/admin/media` | admin | media_admin |
| POST | `/api/admin/media/import/pinterest` | admin | media_admin |
| PUT | `/api/admin/media/{identifier}` | admin | media_admin |
| DELETE | `/api/admin/media/{identifier}` | admin | media_admin |
| POST | `/api/admin/media/{identifier}/rights` | admin | media_admin |
| POST | `/api/admin/media/{identifier}/approve` | admin | media_admin |
| POST | `/api/admin/media/{identifier}/upload` | admin | media_admin |

---

## 11. Administration (`admin.py`)

| Méthode | Chemin | Accès | Description |
| --- | --- | --- | --- |
| GET | `/api/ml/report` | admin | Rapport ML (JSON) depuis le disque. |

---

## 12. Route de secours (`proxy.py`)

| Méthode | Chemin | Accès | Comportement |
| --- | --- | --- | --- |
| GET/POST/PUT/PATCH/DELETE/OPTIONS | `/*` (attrape-tout) | public | Proxy vers `EXPRESS_FALLBACK_URL` si défini ; sinon `404`. Exclu d'OpenAPI. |

Toutes les routes métier historiquement servies par Express disposent désormais
d'un équivalent FastAPI natif ; le proxy ne sert plus que de filet de sécurité
optionnel (voir [ARCHITECTURE.md](./ARCHITECTURE.md#4-backend-express-api-de-secours)).

---

## 13. Fournisseur IA (externe, jamais appelé par le mobile)

Le mobile appelle toujours FastAPI. FastAPI peut appeler OpenRouter côté serveur
si `OPENROUTER_API_KEY` est configurée ; sinon il répond en mode **repli
déterministe** (calculs CIQUAL + recherche catalogue). Aucune clé n'est exposée
au client.
