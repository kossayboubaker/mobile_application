# SPORT ENERGY — EXTERNAL SERVICES CONFIGURATION

> Guide de configuration des services externes. **Aucune valeur de secret ne doit
> figurer ici** — uniquement des noms de variables et des emplacements.
> Les vraies valeurs vivent dans `.env` (local, non versionné) et dans les
> secrets serveur (Supabase / CI), jamais dans Git.

Dernière mise à jour : 2026-12-26

## 1. Variables d'environnement côté Flutter (`--dart-define`)

Définies dans `.env` puis injectées par `run_app.ps1` :

| Variable | Rôle | Emplacement |
| --- | --- | --- |
| `SUPABASE_URL` | Endpoint projet Supabase | `.env` |
| `SUPABASE_ANON_KEY` | Clé publique (anon) Supabase | `.env` |
| `OPENROUTER_API_KEY` | Fallback LLM client (à supprimer — BL-05) | `.env` |
| `JWT_SECRET` | Secret de signature JWT local | `.env` (fort, jamais le défaut) |

Référence des placeholders : `.env.example` (versionné, sans secret).

## 2. Secrets côté serveur (Supabase Edge Functions)

À définir via `supabase secrets set` (jamais dans le dépôt) :

| Secret | Usage |
| --- | --- |
| `OPENROUTER_API_KEY` | Appels LLM serveur (`ai-ask`, `ai-calories`) |
| `GROQ_API_KEY` | Alternative LLM serveur |
| `USDA_API_KEY` | Recherche nutritionnelle (`nutrition-search`) |
| `SUPABASE_SERVICE_ROLE_KEY` | Fourni par Supabase (ne jamais exposer au client) |

### Déploiement des Edge Functions (action opérateur)
```bash
# Nécessite la CLI Supabase et une session authentifiée
supabase functions deploy ai-ask
supabase functions deploy ai-calories
supabase functions deploy ai-meal-analysis
supabase functions deploy nutrition-search
```
> Non exécutable depuis le Cloud actuel (CLI absente). À réaliser par l'opérateur.

## 3. GitHub
- Dépôt : `kossayboubaker/mobile_application` (privé).
- Branches : `main` (référence, jamais éditée directement) ; travail sur
  `trae/agent-eObeRT` et futures branches `trae/*`.
- Publication : push de la branche dédiée + Pull Request (revue manuelle requise).
- CI existante : `.github/workflows/secret-scan.yml` (scanner de secrets).

## 4. Backblaze B2 (stockage média — NON configuré)
- État : aucun code, aucun bucket, aucune clé dans le dépôt.
- Pré-requis avant toute intégration :
  1. Autorisation explicite du propriétaire.
  2. Créer un bucket **privé** ; ne jamais rendre les médias publics.
  3. Application Key avec le **minimum** de permissions (lecture/écriture du
     bucket dédié uniquement).
  4. Stockage des clés côté serveur (Edge Function) — jamais dans l'app cliente.
  5. Aucun abonnement payant, aucune suppression de fichier sans autorisation.
- Variables prévues (noms uniquement, à créer avec l'opérateur) :
  `B2_KEY_ID`, `B2_APPLICATION_KEY`, `B2_BUCKET_NAME`, `B2_ENDPOINT`.

## 5. MongoDB Atlas (NON utilisé par le dépôt)
- Aucune configuration possible tant que la décision de stack (BL-00) n'est pas
  prise. Si une migration est décidée, prévoir : cluster dédié **dev/test**,
  utilisateur à privilèges minimaux, URI stockée en secret serveur (jamais en
  clair), lecture seule par défaut, aucune écriture en production sans accord.

## 6. Pinterest
- Source de référence : `https://www.pinterest.com/kossayboubaker45/_pins/`.
- Usage strictement respectueux des CGU et du droit d'auteur. Aucune
  automatisation d'accès, aucun contournement de protection, aucun téléchargement
  ou redistribution sans autorisation explicite.

## 7. Navigateur Cloud
- MCP `chrome-devtools` disponible mais sans session utilisateur. À utiliser
  uniquement sur des pages publiques d'un environnement de dev/test. Aucun
  contournement d'authentification/CAPTCHA/MFA.
