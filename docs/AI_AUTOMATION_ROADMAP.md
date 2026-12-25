# SPORT ENERGY — AI AUTOMATION ROADMAP

> Feuille de route du développement autonome Cloud. Source de vérité du dépôt :
> GitHub `kossayboubaker/mobile_application` (privé). Ce document est mis à jour à
> chaque exécution ; voir `AI_AUTOMATION_LOG.md` (journal) et
> `AI_AUTOMATION_REPORT.md` (rapport courant).

Dernière mise à jour : 2026-12-26
Branche de travail : `trae/agent-eObeRT` (jamais `main` directement)

## 0. Architecture réelle du dépôt (à préserver)

| Couche | Technologie réellement présente | Statut |
| --- | --- | --- |
| Mobile | Flutter / Dart (`sdk: ^3.9.2`), Material + thème maison `lib/theme/` | Actif |
| Backend | **Supabase** : Edge Functions (Deno/TS) `supabase/functions/*` + Postgres + RLS | Partiel |
| Persistance locale | SQLite (`sqflite`) — source de vérité actuelle | Actif |
| Auth | Locale (JWT `dart_jsonwebtoken` + `bcrypt`), Supabase Auth initialisée mais non utilisée | Partiel |
| Stockage média | Non implémenté (assets embarqués) | Absent |
| Tests | Flutter (`test/`) + scripts Python (`scripts/`) | Actif |

**Écart avec l'instruction globale :** l'instruction mentionne « Backend Python /
FastAPI », « MongoDB Atlas » et « Backblaze B2 ». Le dépôt ne contient **ni
FastAPI, ni MongoDB Atlas**. Conformément à la règle « respecter les technologies
réellement utilisées », aucune migration de techno n'est engagée ; toute bascule
éventuelle relève d'une décision explicite du propriétaire (voir BL-00).

## 1. Priorités (ordre imposé)

1. Sécurité et bugs critiques
2. Fonctionnalités bloquantes / incomplètes
3. Communication Flutter / Backend
4. Base de données (backend)
5. Intégrations Cloud
6. UI/UX
7. Performance
8. Tests et documentation

## 2. Roadmap par lots

### LOT A — Sécurité & fondations (P0)
- [x] Scanner de secrets : corriger le faux positif CI sur `.env.example`
      (scanner `scripts/check_secrets.py`) — **fait 2026-12-26**.
- [ ] Garde de rôle sur toutes les routes (`/admin/*`, `/coach/*`,
      `/nutritionist/*`) — actuellement seule `/workouts` est protégée.
- [ ] Unifier le rôle admin (`Admin` vs `Administrator`/`Superuser`).
- [ ] `JWT_SECRET` : refuser le fallback `dev-secret-change-in-production` en prod.
- [ ] Edge Functions : retirer `--no-verify-jwt`, restreindre le CORS, rate limiting.
- [ ] Supprimer le fallback clé LLM côté client (`GroqService`) → edge functions only.

### LOT B — Intégrité des données
- [ ] Fusionner les deux helpers SQLite (`DatabaseHelper` v5 vs
      `WorkoutDatabaseHelper` v2) sur un seul schéma versionné.
- [ ] Rendre robuste le seed admin (pas d'identifiants en clair documentés).

### LOT C — Fonctionnalités bloquantes (stubs non étiquetés)
- [ ] Réinitialisation de mot de passe (aujourd'hui factice).
- [ ] Pain report : bouton d'envoi + persistance + visibilité coach.
- [ ] Chatbot social factice → vrai service ou retrait.
- [ ] Scan code-barres : vraie caméra + base produits (Open Food Facts).
- [ ] Équipes/coachs/nutritionnistes/défis : brancher sur la DB ou étiqueter DEMO.

### LOT D — Communication Flutter / Backend
- [ ] Migrer l'auth vers Supabase Auth (jetons en stockage sécurisé).
- [ ] Migrations SQL versionnées + RLS (dont la table `completed_sessions`).
- [ ] Compléter le mode hors ligne (résultat IA conservé après rejeu `SyncService`).

### LOT E — Données métier (déjà amorcées)
- [x] Pipeline Python de préparation de datasets (`scripts/`, `data/`).
- [ ] Résoudre les dépendances de données brutes (`data/raw/*`) pour les tests
      pipeline (voir BL-10).

### LOT F — Intégrations Cloud
- [ ] Configurer Supabase (déploiement + secrets côté serveur) — action opérateur.
- [ ] Évaluer/valider le stockage média (Backblaze B2 si autorisé) — voir
      `EXTERNAL_SERVICES_CONFIGURATION.md`.

### LOT G — UI/UX
- [ ] Étendre le thème Athletic Dark aux ~20 écrans restants en vert Material legacy.
- [ ] Composants réutilisables, animations (`flutter_animate`), responsive, a11y.

### LOT H — Performance
- [ ] Listes non-lazy (`assign_program_page`, `body_metrics_page`).
- [ ] Refactor des fichiers > 600 lignes.
- [ ] Pipeline d'assets optimisé.

### LOT I — Tests & documentation
- [x] Documentation persistante d'automatisation (ce lot de fichiers).
- [ ] Tests d'écrans / routes / gardes de rôle.
- [ ] Build release (obfuscation, tree-shaking).

## 3. Prochaine priorité (tête de file)

`docs/AI_AUTOMATION_BACKLOG.md` — **BL-01 : garde de rôle sur les routes**.

## 4. Contraintes d'exécution Cloud (constatées 2026-12-26)

- Flutter / Dart : **absents** de l'environnement Cloud → `flutter analyze` /
  `flutter test` non exécutables ici (voir rapport). Vérifications Dart renvoyées
  vers la machine locale ou un runner doté du SDK.
- `adb` : absent → tests sur téléphone physique non réalisables côté Cloud.
- Supabase CLI / Deno : absents → Edge Functions non compilables localement.
- Disponibles : `python3` (3.14), `node` (24), `git`, réseau via proxy.
- GitHub : dépôt accessible en lecture/écriture (credential-store), `gh` non
  authentifié → PR préparée par branche poussée + lien de comparaison.
