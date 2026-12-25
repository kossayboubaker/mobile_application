# SPORT ENERGY — INTEGRATIONS STATUS

> État **réel et vérifié** des intégrations externes au 2026-12-26.
> Ce fichier ne contient **aucun secret** (clés, tokens, URI) — uniquement des
> noms de variables et l'état de configuration.

| Intégration | Attendue par l'instruction | Présente dans le dépôt | Vérifiée depuis le Cloud | Autorisation manquante |
| --- | --- | --- | --- | --- |
| GitHub | Oui (source de référence) | Oui — `kossayboubaker/mobile_application` | Oui (lecture/écriture via credential-store) | `gh` non authentifié → création de PR manuelle |
| Backend applicatif | FastAPI (Python) | **Non** — remplacé par Supabase Edge Functions (Deno) | N/A | Décision BL-00 |
| Supabase | Non mentionné (mais réellement utilisé) | Oui — `supabase/functions/*` + migrations | Non (CLI absente, secrets opérateur) | Déploiement + secrets côté serveur |
| MongoDB Atlas | Oui | **Non** (le dépôt n'utilise pas MongoDB) | Non | Décision BL-00 |
| Backblaze B2 | Oui (stockage média) | **Non** (aucun code B2) | Non | Compte/clés B2 + autorisation |
| Pinterest | Oui (référence média) | Non (aucune intégration code) | Non | Accès/consentement ; lecture seule uniquement |
| Navigateur Cloud | Optionnel | MCP `chrome-devtools` disponible | Non utilisé | Aucune cible applicative à inspecter |
| Groq / OpenRouter (IA) | — | Oui (fallback client `GroqService`) | Non (pas de secret Cloud) | À déplacer côté serveur (BL-05) |

## Détail

### GitHub
- Dépôt privé de référence, branche par défaut `main` (protégée par la règle
  « ne jamais travailler sur main »).
- Historique local : 1 commit (`e4bf04c`), branche `trae/agent-eObeRT` alignée
  sur `origin/main`.
- `git push` fonctionnel via credential-store ; `gh` **non** authentifié.

### Supabase
- Init côté Flutter (`supabase_flutter`) via `--dart-define` (URL + anon key).
- Edge Functions : `ai-ask`, `ai-calories`, `ai-meal-analysis`,
  `nutrition-search`.
- Migrations SQL présentes : `20261213200000_feature_content.sql`,
  `20261213200100_feature_content_role_guard.sql`.
- Non configuré ni testé depuis le Cloud (pas de CLI, pas de secrets).

### MongoDB Atlas
- **Absent du dépôt.** Aucune URI, aucun driver, aucun modèle. À traiter dans
  BL-00 (décision de stack).

### Backblaze B2
- **Absent du dépôt.** Aucun bucket, aucune clé, aucun mécanisme upload/download
  codé. À traiter dans BL-00 et `EXTERNAL_SERVICES_CONFIGURATION.md`.

### Pinterest
- Source citée : `https://www.pinterest.com/kossayboubaker45/_pins/`.
- Non consultée (aucune session authentifiée, aucune automatisation de scraping).
- Toute constitution de bibliothèque média doit respecter CGU + droits d'auteur ;
  ne rien télécharger/redistribuer sans autorisation explicite.

### Navigateur Cloud
- MCP `chrome-devtools` disponible dans l'environnement, mais **aucune session
  locale de l'utilisateur n'y est accessible**. Aucune authentification/CAPTCHA/MFA
  ne sera contourné.

## Risques de sécurité intégrations
- Ne jamais committer `.env` (déjà ignoré). `.env.example` ne contient que des
  placeholders.
- Rotation recommandée de toute clé IA qui aurait été exposée hors serveur
  (fallback client `GroqService`).
