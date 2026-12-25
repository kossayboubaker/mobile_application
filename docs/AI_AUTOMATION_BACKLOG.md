# SPORT ENERGY — AI AUTOMATION BACKLOG

> Liste ordonnée des tâches du développement autonome Cloud.
> Statuts : `TODO` / `IN_PROGRESS` / `DONE` / `BLOCKED` / `NEEDS_DECISION`.
> Une tâche n'est `DONE` qu'après vérification réelle (test exécuté ou
> inspection de code confirmée). Aucune tâche terminée sans preuve.

Dernière mise à jour : 2026-12-26

| ID | Priorité | Statut | Tâche | Preuve / Note |
| --- | --- | --- | --- | --- |
| BL-00 | P0 | NEEDS_DECISION | Aligner la stack réelle (Flutter+Supabase) vs l'instruction (FastAPI+MongoDB+B2). Décider : conserver l'existant ou planifier une migration. | Écart documenté dans la roadmap §0 |
| BL-01 | P0 | TODO | Garde de rôle sur les routes `/admin/*`, `/coach/*`, `/nutritionist/*` (aujourd'hui non protégées). | `lib/main.dart` table `routes:` |
| BL-02 | P0 | TODO | Unifier le rôle admin (`Admin` vs `Administrator`/`Superuser`). | `auth_service.dart` vs `main.dart`/`profile_page.dart` |
| BL-03 | P0 | TODO | Interdire le `JWT_SECRET` par défaut en production. | `auth_service.dart` |
| BL-04 | P0 | TODO | Edge Functions : JWT vérifié, CORS restreint, rate limiting. | `supabase/functions/*` |
| BL-05 | P0 | TODO | Supprimer le fallback clé LLM côté client (`GroqService`). | `lib/services/groq_service.dart` |
| BL-06 | P1 | TODO | Fusionner `DatabaseHelper` (v5) et `WorkoutDatabaseHelper` (v2). | risque d'intégrité n°1 |
| BL-07 | P1 | TODO | Réinitialisation de mot de passe réelle. | `forgot_password_page.dart` |
| BL-08 | P1 | TODO | Pain report : envoi + persistance + lecture coach. | `pain_report_page.dart` |
| BL-09 | P1 | TODO | Chatbot social : vrai service ou retrait. | `chat_page.dart` |
| BL-10 | P2 | BLOCKED | Tests pipeline Python nécessitant des données brutes absentes (`data/raw/free_exercise_db.json`, `data/raw/ciqual_2025.xlsx`). | `test_pipeline`, `test_download_ciqual_2025` |
| BL-11 | P2 | TODO | Compléter le mode hors ligne (résultat IA conservé). | `sync_service.dart` |
| BL-12 | P2 | TODO | Scan code-barres : caméra + Open Food Facts. | `barcode_scan_page.dart` |
| BL-13 | P1 | TODO | Migration auth Supabase + stockage sécurisé des jetons. | dépend BL-00 |
| BL-14 | P3 | TODO | Étendre le thème Athletic Dark aux écrans legacy. | `lib/theme/` |
| BL-15 | P3 | TODO | Tests de garde de rôle + routes. | `test/` |
| BL-21 | P0 | **DONE** | Corriger le faux positif du scanner de secrets (CI `secret-scan`). | `scripts/check_secrets.py` ; `python3 scripts/check_secrets.py` → exit 0 ; `test_check_secrets` 5/5 |
| BL-22 | P2 | **DONE** | Corriger l'assertion erronée du test d'export catalogue médias. | `test_export_exercise_media_catalog.py` ; 10/10 sur `scripts/prepare_datasets` |

## Légende "Preuve"
- `DONE` BL-21 : scanner exécuté sans finding + 5 tests unitaires verts.
- `DONE` BL-22 : suite `prepare_datasets` 10/10 verte après correction.

## En attente de décision utilisateur
- BL-00 : stack cible.
- D2 (AUDIT_V2) : stubs P0 (reset password / pain report / chat / barcode) →
  brancher ou masquer.
- D3/D4 (AUDIT_V2) : choix 3D et détection de pose.
- D6 (AUDIT_V2) : paiement DEMO vs prestataire réel.
