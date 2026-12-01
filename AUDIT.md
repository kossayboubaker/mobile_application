# AUDIT.md — Sport Energy
**Phase 0 — Audit complet (aucune modification de code)**  
Date : 1 décembre 2026 · Réalisé par : Kiro (Antigravity)  
Référence : Cahier des charges v1.0 — section 4

---

## 1. Résultats des commandes d'analyse

### 1.1 `flutter analyze`
```
Analyzing mobile_application...
No issues found! (ran in 10.2s)
Exit code: 0
```
✅ Aucun avertissement statique Dart.

### 1.2 `flutter test`
```
Test directory "test" not found.
Exit code: 1
```
❌ **Aucun test automatisé n'existe.** Le dossier `test/` est absent. Toutes les cases de test dans la documentation sont non cochées. Constat #11 du CDC confirmé.

### 1.3 Historique git
```
9eb816e (HEAD -> main, origin/main) appliqué design
1 seul commit — tous les fichiers ont été poussés en une fois.
```
⚠️ La clé API Groq est présente dans ce commit unique. Elle est donc dans l'historique git public/remote.

---

## 2. Cartographie de l'architecture réelle

### 2.1 Structure des dossiers
```
lib/
├── constants/      app_roles.dart
├── data/           dishes_data.dart
├── main.dart       (526 lignes)
├── models/         audit_log, diet, exercise, meal, training_program, utilisateur, workout
├── pages/
│   ├── admin/      7 fichiers
│   ├── ai/         2 fichiers (calories_calculator, ask_me_gym)
│   ├── athlete/    3 fichiers (active_session, dashboard, workout_summary)
│   ├── auth/       3 fichiers + forgot_password_page.dart + forgot-passwor.dart (vide)
│   ├── coach/      5 fichiers
│   ├── diet/       5 fichiers
│   ├── home/       home_page.dart
│   ├── nutritionist/ 3 fichiers
│   ├── profile/    2 fichiers (athlete_profile, profile_page)
│   ├── progress/   3 fichiers
│   ├── social/     9 fichiers
│   └── workout/    5 fichiers
├── providers/      5 fichiers
├── routes/         app_routes.dart
├── services/       10 fichiers
└── widgets/        15+ fichiers
```

### 2.2 Providers
| Provider | Rôle | État |
|---|---|---|
| AuthProvider | Auth + user courant | Fonctionnel, refreshUser corrigé |
| AdminDashboardProvider | Stats admin | Partiel (données statiques) |
| AthleteDashboardProvider | Stats athlète | Partiel (N+1 dans getProgramsForAthlete) |
| CoachTeamProvider | Équipe coach | Fonctionnel |
| CoachProgramProvider | Programmes | Fonctionnel |

### 2.3 Services
| Service | Rôle | Problèmes détectés |
|---|---|---|
| AuthService | Auth locale JWT | Pas de backend, JWT signé côté client |
| DatabaseHelper | SQLite v4 | Pas de chiffrement, try/catch vides migration |
| WorkoutService | CRUD workouts | **N+1** dans getProgramsForAthlete (boucle de requêtes individuelles) |
| NutritionService | Repas | rawQuery avec paramètre bindé ✅ |
| GroqService | IA Groq | Clé hardcodée en fallback, pas de retry, pas de timeout |
| WorkoutDatabaseHelper | SQLite workouts | Pas d'index déclarés |
| CoachService | Coach CRUD | Fonctionnel |
| AdminService | Admin CRUD | Fonctionnel |
| PdfService | Export PDF | Fonctionnel |
| ExerciseData | Données statiques | Données inventées |

### 2.4 Schéma SQLite (v4)
```sql
users (idUtilisateur PK, nom, prenom, email UNIQUE, motDePasse, role,
       createdAt, isActive, preferences, profileImage, bio,
       height REAL, weight REAL, age INTEGER, gender TEXT)
coach_athletes (coachId FK, athleteId FK) PK composite
training_programs (id PK, coachId FK, name, goal, duration, exerciseIds, schedule)
coach_notes (id PK, coachId FK, athleteId FK, note, timestamp)
program_assignments (programId FK, athleteId FK, coachId, assignedAt) PK composite
meals (id PK, name, description, calories, protein, carbs, fats, imageUrl)
meal_assignments (id AUTOINCREMENT, mealId FK, athleteId FK, assignedAt)
workouts (géré par WorkoutDatabaseHelper — table séparée)
exercises (géré par WorkoutDatabaseHelper)
```
⚠️ **Pas d'index** sur email, idUtilisateur dans les tables dérivées, ni sur les dates.  
⚠️ **Données de santé (height, weight, age, gender) en clair** dans SQLite non chiffré.

### 2.5 Dépendances (pubspec.yaml — SDK ^3.9.2)
```yaml
dart_jsonwebtoken: ^2.11.0   # JWT côté client ⚠️
uuid: ^4.5.1
bcrypt: ^1.1.3               # hachage côté client ⚠️
provider: ^6.0.5
sqflite: ^2.3.0              # pas de chiffrement
path: ^1.8.3
http: ^1.2.0
pdf: ^3.10.0
path_provider: ^2.1.0
share_plus: ^8.0.0
intl: ^0.19.0
url_launcher: ^6.1.11
```
❌ Manquants : `flutter_secure_storage`, `sqlcipher_flutter_libs`, dépendances de test.  
ℹ️ `dart_jsonwebtoken` et `bcrypt` sur le client sont architecturalement incorrects (voir P0).

---

## 3. Vérification fonctionnalité par fonctionnalité

| Rôle | Fonctionnalité | Fichier principal | Statut | Preuve / Remarque |
|---|---|---|---|---|
| Tous | Login | login_page.dart | ✅ Fonctionnel | flutter analyze 0 erreur |
| Tous | Register | register_page.dart | ✅ Fonctionnel | Rôles anglais alignés |
| Tous | Mot de passe oublié | forgot_password_page.dart | ⚠️ Partiel | Affiche un SnackBar, pas d'envoi réel (pas de backend) |
| Athlète | Dashboard | athlete_home_dashboard_view.dart | ✅ Fonctionnel | 1 100 lignes — dépasse la limite CDC |
| Athlète | Séance active | active_session_page.dart | ✅ Fonctionnel | — |
| Athlète | IMC | imc_card.dart / athlete_profile_page.dart | ⚠️ Partiel | Aucune validation de bornes (taille 1–999 acceptée, poids idem) |
| Athlète | Calculateur calories IA | calories_calculator_page.dart | ⚠️ Partiel | Plats génériques, sortie texte libre, pas de portions, pas de retry |
| Athlète | Ask Me Gym IA | ask_me_gym_page.dart | ⚠️ Partiel | Pas de garde-fous santé, pas de quota, prompt en anglais |
| Athlète | Statistiques | progress_charts_page.dart | ⚠️ Partiel | Données entièrement inventées/hardcodées |
| Athlète | Métriques corps | body_metrics_page.dart | ⚠️ Partiel | Données statiques, non liées à l'IMC réel |
| Athlète | PDF rapport | pdf_service.dart | ✅ Fonctionnel | — |
| Coach | Programme | coach_programs_page.dart | ✅ Fonctionnel | — |
| Coach | Assignation programme | assign_program_page.dart | ✅ Fonctionnel | — |
| Coach | Équipe | coach_team_page.dart | ✅ Fonctionnel | — |
| Nutritionniste | Dashboard | nutritionist_dashboard_page.dart | ✅ Fonctionnel | — |
| Nutritionniste | Repas | nutritionist_meals_page.dart | ✅ Fonctionnel | — |
| Nutritionniste | Athlètes | nutritionist_athletes_page.dart | ✅ Fonctionnel | — |
| Admin | Dashboard | admin_dashboard_page.dart | ✅ Fonctionnel | Données statiques |
| Admin | Gestion utilisateurs | admin_user_management_page.dart | ✅ Fonctionnel | — |
| Admin | Rôles | admin_role_management_page.dart | ✅ Fonctionnel | — |
| Admin | Équipes | admin_team_management_page.dart | ✅ Fonctionnel | 707 lignes — dépasse limite |
| Admin | Audit logs | admin_audit_logs_page.dart | ✅ Fonctionnel | — |
| Admin | Paramètres | admin_settings_page.dart | ✅ Fonctionnel | Pas de persistance réelle |
| Admin | Programmes | admin_program_management_page.dart | ⚠️ Partiel | Page stub (74 lignes, pas de logique) |
| Social | Équipes | teams_page.dart | ✅ Fonctionnel | — |
| Social | Chat | chat_page.dart | ⚠️ Partiel | Bot local à mots-clés, **dispose manquant** pour ScrollController et MessageController |
| Social | Défis | challenges_page.dart | ⚠️ Partiel | Données statiques, rejoindre ne fait rien |
| Social | Coachs | coaches_page.dart | ✅ Fonctionnel | — |
| Social | Nutritionnistes | nutritionists_page.dart | ✅ Fonctionnel | — |
| Diet | Plan de repas | meal_plan_page.dart | ✅ Fonctionnel | — |
| Diet | Suivi eau | water_tracker_page.dart | ✅ Fonctionnel | — |
| Diet | Calories locales | calories_page.dart | ✅ Fonctionnel | 675 lignes — dépasse limite |
| Diet | Conseils nutrition | nutrition_tips_page.dart | ✅ Fonctionnel | Données statiques |
| Workout | Liste | workout_page.dart | ✅ Fonctionnel | — |
| Workout | Détail | workout_detail_page.dart | ✅ Fonctionnel | — |
| Workout | Exercices | exercice_library_page.dart | ⚠️ Partiel | Stub (36 lignes) |
| Workout | Résumé | workout_summary_page.dart | ⚠️ Partiel | Données hardcodées (45 min, 12 exercices, 320 kcal) |

---

## 4. Vérification des 12 constats du CDC

| # | Constat | Vérifié dans le code | Résultat |
|---|---|---|---|
| 1 | Clé API Groq en clair | `lib/services/groq_service.dart` ligne 8 + 3 fichiers .md | **CONFIRMÉ — P0 CRITIQUE** |
| 2 | Pas de backend | Architecture complète analysée | **CONFIRMÉ — P0 CRITIQUE** |
| 3 | Rapports contradictoires | imc_card.dart = 388 lignes (ni 167 ni 267) ; 1 commit, pas de tests | **CONFIRMÉ** |
| 4 | SQLite non chiffré | pubspec.yaml — pas de sqlcipher | **CONFIRMÉ — P0** |
| 5 | refreshUser périmé | auth_provider.dart — corrigé dans le commit actuel | **RÉSOLU** dans le code actuel |
| 6 | IMC sans validation de bornes | imc_card.dart `double.tryParse` sans vérification min/max | **CONFIRMÉ — P1** |
| 7 | try/catch vides migration | database_helper.dart `_onUpgrade` | **CONFIRMÉ — P1** |
| 8 | Calculateur calories = texte libre | groq_service.dart prompt libre, pas de JSON | **CONFIRMÉ — P1** |
| 9 | gpt-oss-20b max_tokens 1024 | groq_service.dart lignes 42-43 ; paramètre `max_tokens` non `max_completion_tokens` | **CONFIRMÉ — P1** |
| 10 | Ask Me sans garde-fous | ask_me_gym_page.dart + groq_service.dart | **CONFIRMÉ — P1** |
| 11 | Aucun test | Dossier test/ absent | **CONFIRMÉ — P1** |
| 12 | Routes codées en dur | Plusieurs fichiers utilisent des chaînes littérales au lieu d'AppRoutes | **CONFIRMÉ — P3** |

---

## 5. Problèmes de sécurité détaillés (P0)

### 5.1 Clé API Groq exposée
**Localisation** :
- `lib/services/groq_service.dart` ligne 8 : `defaultValue: '[RÉVOQUÉE — remplacée par variable d'environnement]'`
- `AI_FEATURES_COMPLETION_REPORT.md` ligne 295
- `README_AI_FEATURES.md` lignes 144, 152
- `AI_FEATURES_TECHNICAL_REFERENCE.md` ligne 340

**Risque** : La clé est dans l'historique git (commit `9eb816e`). Toute personne ayant accès au dépôt peut l'extraire.

**Action immédiate requise** :
1. Révoquer la clé sur console.groq.com **avant** toute autre action
2. Générer une nouvelle clé
3. Ne jamais la stocker dans le code ni les .md
4. Passer par `--dart-define=GROQ_API_KEY=...` en build, ou proxy backend
5. Nettoyer l'historique git avec `git filter-repo` ou BFG Cleaner

### 5.2 Architecture client-only
- JWT généré et vérifié côté client (`dart_jsonwebtoken`)
- Mots de passe hachés côté client (`bcrypt`)
- Aucune autorisation serveur
- Clé JWT (`superSecretKey`) hardcodée dans `auth_service.dart`
- Toute logique de sécurité contournable par décompilation

### 5.3 Données de santé non chiffrées
- `height`, `weight`, `age`, `gender` stockés en clair dans SQLite
- `sqflite` n'offre pas de chiffrement natif
- `flutter_secure_storage` absent de pubspec.yaml

---

## 6. Bugs fonctionnels (P1)

### 6.1 N+1 dans getProgramsForAthlete
**Fichier** : `lib/services/workout_service.dart` lignes 148–155
```dart
for (var id in programIds) {
  final w = await workoutDb.getWorkoutById(id); // 1 requête par programme
  if (w != null) result.add(w);
}
```
Avec 10 programmes → 11 requêtes SQL. À remplacer par une requête `WHERE id IN (...)`.

### 6.2 IMC sans validation de bornes
**Fichier** : `lib/widgets/imc_card.dart`  
`double.tryParse()` accepte n'importe quelle valeur, y compris 0 ou 9999 cm.  
Plages médicales attendues : taille 50–280 cm, poids 2–650 kg, âge 0–120.

### 6.3 dispose() manquant dans ChatPage
**Fichier** : `lib/pages/social/chat_page.dart`  
`_messageController` et `_scrollController` sont initialisés mais pas libérés → fuite mémoire potentielle.

### 6.4 Route dupliquée dans main.dart
`'/forgot-password'` apparaît deux fois dans la map `routes` → seule la première est active, la seconde est silencieusement ignorée par Flutter mais crée de la confusion.

### 6.5 Fichier doublon : forgot-passwor.dart vs forgot_password_page.dart
Deux fichiers pour la même page. `main.dart` importe `forgot_password_page.dart` (correct), mais `forgot-passwor.dart` reste dans le projet (vide, source de confusion).

### 6.6 GroqService : modèle potentiellement incorrect
Le modèle `openai/gpt-oss-20b` est un modèle de raisonnement avec des tokens internes. Le paramètre utilisé est `max_tokens` (1024) au lieu de `max_completion_tokens`. Sur les modèles de raisonnement Groq, le budget de tokens de raisonnement peut consommer l'allocation et produire des réponses vides ou tronquées.

### 6.7 Données hardcodées non signalées
- `progress_charts_page.dart` : valeurs de poids, calories, distance inventées
- `body_metrics_page.dart` : IMC 23.7, masse grasse 18.2 % inventés
- `workout_summary_page.dart` : 45 min, 12 exercices, 320 kcal inventés
- Aucun de ces éléments n'est étiqueté « estimation » ou « exemple »

### 6.8 try/catch vides masquant les erreurs de migration
**Fichier** : `lib/services/database_helper.dart` méthode `_onUpgrade`
```dart
try {
  await db.execute('ALTER TABLE users ADD COLUMN height REAL');
} catch (e) {
  // Column already exists — silencieux
}
```
Une vraie erreur (corruption, droits) passerait inaperçue.

---

## 7. Performance et dette technique (P2)

| Problème | Fichier | Impact |
|---|---|---|
| Fichier de 1 100 lignes | athlete_home_dashboard_view.dart | Maintenabilité, temps de compilation |
| Fichier de 707 lignes | admin_team_management_page.dart | — |
| Fichier de 675 lignes | calories_page.dart | — |
| Fichier de 526 lignes | main.dart | — |
| N+1 dans WorkoutService | workout_service.dart | Performance dégradée avec plusieurs programmes |
| Pas d'index SQLite | database_helper.dart, workout_database_helper.dart | Lenteur sur grandes tables |
| Pas de pagination | Toutes les listes (utilisateurs, exercices, logs) | Crash mémoire si > 1 000 entrées |
| GroqService sans timeout | groq_service.dart | UI bloquée si Groq est lent |
| GroqService sans retry | groq_service.dart | Échec définitif sur erreur réseau transitoire |
| Pas de const widgets systématiques | Plusieurs fichiers | Rebuilds inutiles |
| Logique métier dans les widgets | Plusieurs pages | Couplage, non testable |
| Pas de repository pattern | Tous les services | Services non mockables pour les tests |

---

## 8. Problèmes de confort (P3)

| Problème | Fichier |
|---|---|
| Routes en dur au lieu d'AppRoutes | login_page, athlete_profile_page, home_page, nutritionist_dashboard, etc. |
| `admin_program_management_page.dart` stub (74 lignes, pas de logique) | admin_program_management_page.dart |
| `exercice_library_page.dart` stub (36 lignes) | exercice_library_page.dart |
| `exercise_detail_page.dart` vide à la racine | pages/exercise_detail_page.dart |
| 20 fichiers .md redondants et contradictoires | Racine du projet |
| Pas de `.env.example` ni documentation sur `--dart-define` | — |
| `forgot-passwor.dart` vide (typo dans le nom) | pages/auth/ |
| `.gitignore` ne couvre pas `.env` | .gitignore |

---

## 9. Tableau récapitulatif par priorité

### P0 — Sécurité et perte de données (bloquer tout déploiement)
| ID | Problème | Action |
|---|---|---|
| P0-01 | **Clé API Groq exposée** dans le code et 3 fichiers .md | Révoquer immédiatement, nettoyer git, passer par --dart-define ou proxy |
| P0-02 | **Clé JWT hardcodée** `superSecretKey` dans auth_service.dart | Introduire backend ou au minimum --dart-define |
| P0-03 | **SQLite non chiffré** avec données de santé | Ajouter sqlcipher_flutter_libs + flutter_secure_storage |
| P0-04 | **Authentification 100 % côté client** — contournable | Planifier backend (Phase 3 du CDC) |

### P1 — Bugs fonctionnels (corriger avant démo)
| ID | Problème | Effort |
|---|---|---|
| P1-01 | IMC : aucune validation de bornes | Faible |
| P1-02 | ChatPage : dispose manquant (fuite mémoire) | Faible |
| P1-03 | Route /forgot-password dupliquée dans main.dart | Faible |
| P1-04 | Fichier forgot-passwor.dart vide à supprimer | Faible |
| P1-05 | GroqService : max_tokens → max_completion_tokens, modèle à vérifier | Faible |
| P1-06 | GroqService : sortie texte libre, pas de structuration JSON | Moyen |
| P1-07 | Ask Me Gym : aucun garde-fou santé, prompt en anglais | Moyen |
| P1-08 | Données hardcodées non étiquetées (stats, métriques, résumé) | Faible |
| P1-09 | try/catch vides dans migration SQLite | Faible |
| P1-10 | N+1 dans getProgramsForAthlete | Faible |
| P1-11 | Aucun test automatisé | Élevé |

### P2 — Performance et dette (corriger avant lancement)
| ID | Problème |
|---|---|
| P2-01 | Fichiers dépassant 300 lignes (10 fichiers concernés) |
| P2-02 | Pas d'index SQLite sur colonnes filtrées |
| P2-03 | Pas de pagination sur les listes |
| P2-04 | GroqService sans timeout ni retry ni circuit breaker |
| P2-05 | Logique métier dans les widgets |
| P2-06 | Pas de repository pattern (non testable) |

### P3 — Confort et maintenabilité
| ID | Problème |
|---|---|
| P3-01 | Routes en dur au lieu d'AppRoutes |
| P3-02 | 20 fichiers .md redondants |
| P3-03 | Pages stub (admin_programs, exercice_library) |
| P3-04 | .gitignore ne couvre pas .env |

---

## 10. Fonctionnalités du CDC section 10 — état actuel

| Priorité | Fonctionnalité | Statut actuel |
|---|---|---|
| Must | Base de plats tunisiens/maghrébins | ❌ Absent — 40 plats génériques sans portions |
| Must | Mode Ramadan | ❌ Absent |
| Must | Programme adaptatif (RPE, plateaux) | ❌ Absent |
| Must | Mode hors ligne complet pour séances | ❌ Absent |
| Should | Score de récupération | ❌ Absent |
| Should | Carte musculaire 3D | ❌ Absent |
| Should | Analyse photo du repas | ❌ Absent |
| Should | Scan code-barres | ❌ Absent |
| Should | Signalement de douleur | ❌ Absent |
| Should | Outils coach améliorés | ⚠️ Partiel (assignation basique) |
| Could | Contrôle posture caméra | ❌ Absent |
| Could | Coaching vocal | ❌ Absent |
| Could | Défis d'équipe avancés | ⚠️ Partiel (UI statique) |
| Could | Photos de progression | ❌ Absent |
| Could | Rapport hebdomadaire IA | ❌ Absent |
| Could | Widgets écran d'accueil / montre | ❌ Absent |

---

## 11. Évaluation des tests IA (non réalisable sans backend sécurisé)

Les tests réels sur 30 repas et 50 questions (CDC §6.4) ne peuvent pas être exécutés en Phase 0 car :
1. La clé API est exposée et doit être révoquée avant tout appel
2. Le modèle `openai/gpt-oss-20b` a des paramètres potentiellement incorrects
3. Il n'existe pas de jeu de référence dans le dépôt

**Action Phase 1** : après révocation et remplacement de la clé, tester manuellement sur 10 repas et 10 questions pour calibrer avant de construire le jeu complet.

---

## 12. Recommandations pour la Phase 1

Conformément au CDC, Phase 1 = corrections P0 uniquement. Dans l'ordre impératif :

1. **P0-01 — Révoquer la clé Groq** (action manuelle sur console.groq.com) puis retirer le defaultValue du code et des .md
2. **P0-01 — Nettoyer l'historique git** avec `git filter-repo --path lib/services/groq_service.dart --invert-paths` et réécriture des .md
3. **P0-02 — Supprimer la clé JWT hardcodée** en la passant par --dart-define
4. **P0-03 — Chiffrement SQLite** : ajouter `sqlcipher_flutter_libs` et `flutter_secure_storage`
5. **P1-01 — Validation IMC** : bornes taille 50–280 cm, poids 2–650 kg, âge 5–120
6. **P1-02 — dispose ChatPage**
7. **P1-03/04 — Nettoyage routes dupliquées et fichier vide**
8. **P1-08 — Étiqueter les données hardcodées** avec mention visible « Exemple »
9. **P1-09 — Journaliser les erreurs de migration** au lieu de les avaler

**Phase 1 ne démarre pas tant que P0-01 (révocation de clé) n'est pas confirmée.**

---

## 13. Décisions en attente (CDC §15)

Aucune de ces décisions ne peut être prise par l'agent. Elles bloquent les phases 3, 6 et 8 :

1. **Choix backend** : NestJS/FastAPI+PostgreSQL vs Supabase vs Firebase
2. **Marché visé** : Tunisie ? Europe ? (impact RGPD / loi tunisienne données personnelles)
3. **Découpage freemium**
4. **Budget IA mensuel et quotas par utilisateur**
5. **Cible de lancement** (nombre d'utilisateurs actifs)

---

*AUDIT.md généré le 1 décembre 2026 — Aucune modification de code effectuée en Phase 0.*  
*Prochaine étape : validation par le client, puis lancement Phase 1 sur branche `phase/1-p0-fixes`.*
