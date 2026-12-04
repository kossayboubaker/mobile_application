# Implementation Plan — Sport Energy v2 (Groupes A–D)

Worktree: `c:\Users\kossa\OneDrive\Desktop\mobile_application` (branch `phase/1-data-preparation`, HEAD 4878fba). Baseline: `flutter analyze` = 0 issues, `flutter test` = 66/66 pass. All commits are local only, never push. Use `;` not `&&` in PowerShell. Read every file before editing it.

Contradictions found between the brief and the actual code (verified by reading the code):

1. **B1 already done**: `main.dart` already uses `SportEnergyTheme.darkTheme()`; there is no `ColorScheme.fromSeed(0xFF2E7D32)` left. Theme files exist (`lib/theme/sport_energy_colors.dart`, `sport_energy_text_styles.dart`, `sport_energy_theme.dart`) with slightly different hexes than the brief (background 0xFF090B0A vs #0D0D0D, lime 0xFFB7FF35 vs #C8FF00) — keep the existing tokens, do not churn them.
2. **B2/B3 already done**: `home_page.dart` and `athlete_home_dashboard_view.dart` contain no `0xFF2E7D32` and no `0xFFF5F5F5`/white cards — they are fully dark-themed. The REAL remaining theme work is ~38 other files (admin, diet, social, progress, coach, nutritionist, athlete extras, subscription_page, add_edit_workout_dialog) that still hardcode `0xFF2E7D32`/`0xFF4CAF50` and white backgrounds. Group B is therefore a sweep of those files.
3. **D1 already fixed**: `workout_detail_page.dart` already renders `SportImage`; no `Text(workout.imageUrl)` exists anywhere in lib/. D1 is a verify-only item: if nothing to fix, skip the commit and record it as already-fixed.
4. **A2**: there is no literal API key in `groq_service.dart` — keys come from `--dart-define` (`OPENROUTER_API_KEY`/`GROQ_API_KEY`). The client-side risk is the fallback *call* in `AiProxyService`. Also note: `sync_service.dart` calls `GroqService()` directly (offline queue replay) — outside the brief's scope, leave it, but note it as a known remaining risk in the commit body/findings.
5. **A3**: `AppRoutes.athletePrograms` and `AppRoutes.programDetail` are defined in `app_routes.dart` and referenced nowhere else (verified by search) → safe to delete.
6. **A1**: `DatabaseHelper._onCreate` (v5) does NOT create `workouts`/`exercises` (confirmed) — only `WorkoutDatabaseHelper` does. `program_assignments` has an FK to `workouts(id)` even though `workouts` was never created by the main helper, so the new DDL must run before `program_assignments` in `_onCreate`.
7. **C**: the `Exercise` model (`lib/models/exercise.dart`) has no `muscleGroups`/`equipment` fields — they must be added as optional constructor params (defaults `[]` / `'Non spécifié'`) so DB persistence (fixed column map) and existing constructors compile unchanged. The 10 new exercises live in `ExerciseDataService` static data only; they are not persisted.
8. **D2**: `SocialNavigationPage` is currently an orphan widget (defined in `main.dart`, referenced nowhere). Keep the page (no feature deletion), only replace the fake stats.
9. **Test baseline**: `test/utils/validation_test.dart` exists and passes — do not touch test files beyond what a change requires.

---

## GROUPE A — commit 1: `fix(db): unify WorkoutDatabaseHelper to share DatabaseHelper connection - A1`

- [ ] 1. Move workouts/exercises DDL + default seeding into `DatabaseHelper` (`lib/services/database_helper.dart`):
  - Bump DB version 5 → 6.
  - Add a private `_createWorkoutTables(Database db)` (DDL copied from `WorkoutDatabaseHelper._createWorkoutTables`, `CREATE TABLE IF NOT EXISTS` + the 2 indexes) and `_seedDefaultWorkouts(Database db)` (the 2 workouts + 3 exercises from `WorkoutDatabaseHelper._createDefaultWorkouts`; guard: `SELECT COUNT(*) FROM workouts` == 0 before seeding).
  - `_onCreate`: call `_createWorkoutTables(db)` BEFORE creating `program_assignments` (FK references `workouts(id)`), then `_seedDefaultWorkouts(db)`.
  - `_onUpgrade`: add `if (oldVersion < 6) { await _createWorkoutTables(db); await _seedDefaultWorkouts(db); }`.
  - `_initDatabase`: add the same `CREATE TABLE IF NOT EXISTS` workout/exercise statements to the defensive post-open block (covers DBs already at v5 where onUpgrade to 6 already ran or where tables pre-exist — IF NOT EXISTS makes both idempotent).
  - Files: `lib/services/database_helper.dart`
- [ ] 2. Delegate `WorkoutDatabaseHelper` to `DatabaseHelper` (`lib/services/workout_database_helper.dart`):
  - Replace the class's `static Database? _database`, `get database`, `_initDatabase`, `_onUpgrade`, `_ensureWorkoutTablesExist`, `_createWorkoutTables`, `_onCreate`, `_createDefaultWorkouts` with `Future<Database> get database async => DatabaseHelper().database;`.
  - Keep ALL CRUD methods (insertWorkout, getAllWorkouts, getWorkoutsByIds, getWorkoutById, updateWorkout, deleteWorkout, insertExercise, getExercisesForWorkout, updateExercise, deleteExercise, getWorkoutsPaginated, close) untouched.
  - Remove now-unused imports (`package:path/path.dart`, the `openDatabase`/`getDatabasesPath` usage); add `import 'database_helper.dart';`. Careful: `close()` closes the SHARED connection — acceptable, it already did; keep as-is.
  - Files: `lib/services/workout_database_helper.dart`
  - Verify: `flutter analyze` (0 issues) and `flutter test` (all pass). This removes the v5-vs-v2 double-open of `sport_energy.db` (sqflite rejects a lower version on second open, which is the bug being fixed).

## GROUPE A — commit 2: `fix(security): remove direct GroqService fallback from AiProxyService - A2`

- [ ] 3. In `lib/services/ai_proxy_service.dart`: delete the `_fallback` field, the `groq_service.dart` import, and both fallback call sites. Both `calculateCalories` and `askGymQuestion`: when Supabase is not configured, or the Edge Function throws, or returns no usable `result`, return `'Service IA temporairement indisponible. Réessayez dans quelques instants.'`. Keep the existing offline message for `!ConnectivityService().isOnline`. Update the class doc comment (no more "fallback Groq direct").
  - Files: `lib/services/ai_proxy_service.dart`
- [ ] 4. In `lib/services/groq_service.dart`: add a header comment block right above `class GroqService` (French, per brief): `// USAGE DÉVELOPPEMENT UNIQUEMENT — en production, passer par AiProxyService/Supabase Edge Functions. Ne jamais embarquer ni distribuer de clé API côté client (les clés arrivent via --dart-define et ne doivent être définies qu'en dev).` Note in the commit body that `sync_service.dart` still uses GroqService directly for offline-queue replay (out of scope, documented).
  - Files: `lib/services/groq_service.dart`
  - Verify: `flutter analyze` 0 issues; `flutter test` green (incl. `test/services/ai_proxy_test.dart` — only an instantiation test, must keep passing).

## GROUPE A — commit 3: `fix(routing): remove orphan AppRoutes constants - A3`

- [ ] 5. Delete the two unused constants `athletePrograms` and `programDetail` from `lib/routes/app_routes.dart` (verified: zero references outside the file; they are not in `main.dart`'s routes map). Run the search again before deleting to confirm no usage appeared. If a usage is found, instead wire them into `main.dart` routes toward existing pages — do not delete.
  - Files: `lib/routes/app_routes.dart`
  - Verify: `flutter analyze` 0 issues, `flutter test` green.

## GROUPE B — commit: `feat(theme): apply Athletic Dark theme consistently across remaining pages - B`

- [ ] 6. Theme files: verify only (they already implement Athletic Dark; main.dart already applies `SportEnergyTheme.darkTheme()`). Do NOT change the token hexes. If `sport_energy_text_styles.dart` or `sport_energy_theme.dart` reference missing tokens, fix; otherwise no edit.
  - Files: `lib/theme/*` (read-only check)
- [ ] 7. Sweep the ~38 files still carrying the old light/green look. Full list (from search, re-run to refresh): `lib/pages/subscription_page.dart`, all 9 `lib/pages/admin/*` pages, `lib/pages/athlete/{recovery_score,rpe_feedback,workout_summary}_page.dart`, `lib/pages/auth/forgot_password_page.dart`, `lib/pages/coach/{assign_program,coach_programs}_page.dart`, `lib/pages/diet/{calories,diet,meal_journal,meal_plan,nutrition_tips,ramadan_mode,water_tracker}_page.dart`, `lib/pages/nutritionist/{nutritionist_athletes,nutritionist_meals}_page.dart`, `lib/pages/progress/{body_metrics,progress_charts,progress}_page.dart`, all 10 `lib/pages/social/*` pages, `lib/pages/workout/workout_page.dart` (white bg only), `lib/widgets/add_edit_workout_dialog.dart`, `lib/widgets/imc_card.dart`, `lib/widgets/common/premium_guard.dart`. Re-run `Get-ChildItem -Recurse lib -Filter *.dart | Select-String -Pattern '0xFF2E7D32|0xFF4CAF50' -List` and `... 'backgroundColor: Colors\.white|0xFFF5F5F5'` to get the live list before editing.
  - Mechanical mapping (colors only, NO restructuring): `Color(0xFF2E7D32)` → `SportEnergyColors.lime`; `Color(0xFF4CAF50)` in gradients → `SportEnergyColors.limeMuted`; `backgroundColor: Colors.white` on Scaffolds → `SportEnergyColors.background`; white card/container fills (`color: Colors.white` inside `BoxDecoration`) → `SportEnergyColors.surface`; `foregroundColor: Colors.white` on lime-filled buttons → `SportEnergyColors.onLime`; `activeThumbColor: Color(0xFF2E7D32)` → `SportEnergyColors.lime`. Do NOT touch `Colors.white` used for icon/text color on dark surfaces — map those to `SportEnergyColors.textPrimary` only when they sit on a now-dark background (use judgment, minimal edits). Add `import '../../theme/sport_energy_colors.dart';` (correct relative depth per file) where missing.
  - `home_page.dart` and `athlete_home_dashboard_view.dart`: no change needed (already themed) — verify only.
  - Verify: `flutter analyze` 0 issues; `flutter test` green (note `test/widgets/workout_ui_test.dart` asserts theme tokens; theme files untouched so it stays green); spot-check that grep for `0xFF2E7D32` in `lib/` returns 0 matches.

## GROUPE C — commit 1: `feat(exercises): enrich exercise catalog, fix dead video URLs - C1`

- [ ] 8. Add optional fields to `lib/models/exercise.dart`: `final List<String> muscleGroups;` (default `const []`) and `final String equipment;` (default `'Non spécifié'`) as optional named constructor params. No other change; all existing call sites compile.
- [ ] 9. Rewrite the catalog in `lib/services/exercise_data.dart`:
  - `videoUrl: ''` on ALL exercises (existing 4 included — they point to example.com, dead).
  - Normalize existing 4 imageUrls to `https://images.unsplash.com/photo-XXX?w=400&q=80` format.
  - Add the 10 exercises from the brief with French names, `category` from {Cardio, Musculation, Flexibilité, HIIT, Yoga, Plein air}, `muscleGroups`, `equipment`, French `instructions` (4–6 numbered steps each), `difficulty` in {Débutant, Intermédiaire, Avancé}, `imageUrl` = `https://images.unsplash.com/photo-<id>?w=400&q=80`, `videoUrl: ''`. The 10 (photo ids verbatim from the brief): Squat (Musculation, Quadriceps/Fessiers, Aucun, Débutant, photo-1566241440091-ec10de8db2e1); Fente avant (photo-1534258936925-c58bed479fcb); Planche (Gainage) (photo-1571019613454-1cb2f99b2d8b); Pompes inclinées (photo-1598971639058-fab3c3109a00); Soulevé de terre roumain (photo-1517963879433-6ad2b056d712); Tractions (photo-1578762560042-46ad127c82ce); Burpee (photo-1601422407692-ec4eeec1d9b3); Mountain Climber (photo-1538805060514-97d9cc17730c); Étirement quadriceps debout (photo-1566241477600-ac026ad43874); Salutation au soleil (photo-1575052814086-f385e2e2ad1b). Assign sensible duration/repetitions/sets per exercise.
  - Add the comment: `// Données: ExerciseDB (https://github.com/yuhonas/free-exercise-db) — Licence à vérifier pour usage commercial.`
  - Files: `lib/models/exercise.dart`, `lib/services/exercise_data.dart`
  - Verify: `flutter analyze` 0 issues, `flutter test` green.

## GROUPE C — commit 2: `feat(exercises): enrich exercise detail page - C2`

- [ ] 10. In `lib/pages/workout/exercice_detail_page.dart` (already partially rich; keep existing structure):
  - Add a "Muscles sollicités" section: `StatusBadge` per entry of `exercise.muscleGroups` (only when non-empty), plus an equipment badge (`Icons.build_outlined` or similar).
  - Add a video placeholder card when `exercise.videoUrl.isEmpty`: styled `SportEnergyColors.surface` container, centered `Icons.play_circle_outline` (lime), text `'Vidéo disponible dans une prochaine mise à jour'`. If `videoUrl` is non-empty keep current behavior (none currently).
  - Add a `PrimaryActionButton` 'Ajouter à ma séance' shown only when the current user's role contains 'athlete' (read `Provider.of<AuthProvider>(context, listen: false).user?.role` — needs `package:provider` + auth_provider import, same pattern as `home_page.dart`). On tap: `Navigator.pushNamed(context, AppRoutes.workouts)` (sends the athlete to pick a séance; there is no per-séance add flow yet — do not invent persistent behavior).
  - Files: `lib/pages/workout/exercice_detail_page.dart`
  - Verify: `flutter analyze` 0 issues, `flutter test` green.

## GROUPE D — commits: `fix(ui): ...` (per fix)

- [ ] 11. D1 — verify-only: re-run `Get-ChildItem -Recurse lib -Filter *.dart | Select-String -Pattern 'Text\(.*imageUrl'`. Expected: no matches (`workout_detail_page.dart` already uses `SportImage`). If a match appears, replace that `Text(...imageUrl...)` with `SportImage`. If nothing to change, do NOT create an empty commit — record "D1 already fixed" in findings.
- [ ] 12. D2 — in `lib/main.dart`, `SocialNavigationPage`: replace the `_CommunityStat` row ('150+', '25', '12', '8') with a single honest centered text: `'Rejoignez la communauté Sport Energy'` styled with `SportEnergyColors.textSecondary`, inside the existing container (lime border, `surface` fill). Delete the now-unused `_CommunityStat` widget class. Commit: `fix(ui): remove hardcoded community stats in SocialNavigationPage - D2`.
  - Files: `lib/main.dart`
  - Verify: `flutter analyze` 0 issues, `flutter test` green.

## Final gate (after all groups)

- [ ] 13. Full verification: `flutter analyze` (0 issues) ; `flutter test` (all pass). Reviewer writes `.agents/tasks/review.json` with `{"verdict": "APPROVED" | "CHANGES_REQUESTED", findings, reviewDoc}`; loop fixes until APPROVED.

Group order: A (P0 critical) → B (theme sweep) → C (catalog) → D (UI fixes). Groups are independent of each other; order follows the brief's priority.
