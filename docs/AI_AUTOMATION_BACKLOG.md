# AI Automation Backlog — Sport Energy

Liste dynamique des exigences du propriétaire, changements de priorité, bugs, améliorations
et nouvelles exigences techniques. Le propriétaire peut ajouter / retirer / reprioriser à tout
moment ; toute reprise lit ce fichier en premier.

Statuts : `à faire` · `en cours` · `fait` · `bloqué` · `à décider (propriétaire)`.

---

## 1. Demandes propriétaire (cette session)

_Aucune nouvelle demande explicite fournie. Les sessions suivantes complètent cette section._

## 2. Prioritaires (issus des audits)

| # | Exigence | Phase | Statut | Notes |
| --- | --- | --- | --- | --- |
| B1 | Mode de test backend hors-ligne (mongomock) | P8 | fait | Session 001. 54 passés / 0 échec. |
| B2 | Compléter `create_program_page.dart` (2 TODO) ou le retirer du routage | P5/P7 | à décider (propriétaire) | Doublon avec `add_edit_workout_dialog.dart`. |
| B3 | Persistance sécurisée du refresh token Flutter (`flutter_secure_storage`) | P4 | à faire | `token_storage.dart` existe ; à vérifier/câbler. |
| B4 | Quotas IA par utilisateur + cache + feedback | P9 | à faire | Actuellement rate-limit par IP uniquement. |
| B5 | Flutter : blocage/alerte seuils IMC pour < 18 ans | P7 | à faire | À valider côté produit. |
| B6 | Migration SQLite→Mongo idempotente (mesures, séances, eau) | P3 | à faire | Plan documenté (`MIGRATION_GAP_ANALYSIS.md`), non exécuté. |
| B7 | Tests de parité live en CI (serveurs Express+FastAPI) | P8/P10 | bloqué | Nécessite services lancés + Atlas. |
| B8 | Dictionnaire KPI (formule/source/limites) | P9/P10 | à faire | Audit BI. |
| B9 | Moteur de programme adaptatif par règles (déterministe) | P7 | à faire | Absent du cahier des charges actuel. |

## 3. Bugs / risques connus

| # | Description | Gravité | Statut |
| --- | --- | --- | --- |
| R1 | Propriété serveur sur écritures santé (IDOR) | haute | à vérifier | FastAPI applique `athlete_id`/`userId` ; à re-tester sur les routes restantes. |
| R2 | Performance mot de passe oublié : aucun envoi e-mail (jeton non journalisé) | moyenne | à faire | Intégrer SMTP ou flow sécurisé. |
| R3 | Rebond graphiques si données insuffisantes | faible | à faire | Ajouter état « pas assez de données ». |

## 4. Améliorations non bloquantes

- Historique CV : file de synchronisation hors-ligne + export CSV/PDF.
- Anatomie 3D : enrichir le modèle + liens vers fiches d'exercices.
- Accessibilité : tailles de texte dynamiques, contrastes des graphiques.
- Vidéos : sous-titres / descriptions localisées.

## 5. Journal des changements de priorité

- 2026-12-26 : priorisation de B1 (débloquer les tests) — réalisée.
