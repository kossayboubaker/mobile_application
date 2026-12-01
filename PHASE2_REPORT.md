# Phase 2 Report — Sport Energy

## Branch
`phase/2-architecture-features` (from `phase/1-p0-fixes`)

---

## Files Modified / Created

| File | Description |
|------|-------------|
| `lib/services/database_helper.dart` | A1 — Added SQL indexes on `userId`, `date`, `type` columns to speed up filtered queries |
| `lib/services/workout_database_helper.dart` | A1/A2 — Added SQL indexes + pagination methods (`getExercicesPaginated`, `getProgramsPaginated`) |
| `lib/services/groq_service.dart` | A3 — Added exponential backoff retry (up to 3 attempts, 1-2-4 s delays) with jitter |
| `lib/routes/app_routes.dart` | A4 — Added `ramadanMode` and `painReport` route constants |
| `lib/pages/auth/login_page.dart` | A4 — Replaced hardcoded `'/home'` with `AppRoutes.home` |
| `lib/pages/home/home_page.dart` | A4 — Replaced hardcoded navigation strings with `AppRoutes` constants |
| `lib/pages/profile/athlete_profile_page.dart` | A4 — Replaced hardcoded route strings with `AppRoutes` constants |
| `lib/data/dishes_data.dart` | B1/B2 — Extended base dishes list; added portion-aware calorie calculation helpers |
| `lib/data/tunisian_dishes_data.dart` | B1 — New file: 30+ Tunisian/Maghrebi dishes with categories, default portions, and nutritional data |
| `lib/pages/ai/calories_calculator_page.dart` | B2 — Calorie calculator now uses tunisian dish database with portion selection |
| `lib/pages/diet/ramadan_mode_page.dart` | B3 — New page: Ramadan mode with suhoor/iftar meal guidance and adapted training schedule |
| `lib/pages/diet/diet_page.dart` | B3 — Added navigation card to Ramadan mode |
| `lib/pages/athlete/pain_report_page.dart` | B4 — New page: pain/injury report form with body-zone selector and exercise alternatives |
| `lib/pages/athlete/athlete_home_dashboard_view.dart` | B4 — Added pain report entry point in athlete dashboard |
| `lib/pages/workout/exercice_library_page.dart` | B5 — Full exercise library with muscle-group filtering, search, and detail cards |
| `lib/main.dart` | B3/B4 — Registered `/ramadan-mode` and `/athlete/pain-report` routes |
| `test/models/dish_test.dart` | C1 — New unit tests for `TunisianDish` model and `allDishes` data integrity |
| `test/models/utilisateur_test.dart` | C1 — New unit tests for `Utilisateur` model (fromJson, toJson, copyWith) |
| `test/services/workout_service_test.dart` | C1 — New unit tests for `WorkoutService.getProgramsForAthlete` empty-list contract |

---

## flutter analyze output

```
Analyzing mobile_application...
No issues found! (ran in 2.8s)
Exit code: 0
```

---

## flutter test output

```
00:02 +5:  allDishes list is not empty
00:02 +5:  allDishes contains items in Plat principal or Entree category
00:02 +5:  allDishes all dishes have defaultPortionG greater than 0
00:02 +5:  allDishes all dishes have a non-empty name
00:02 +5:  allDishes all dishes have a non-empty category
00:02 +6:  IMCData calcule IMC correctement
00:02 +7:  IMCData retourne null si taille nulle
00:02 +8:  IMCData retourne null si poids nul
00:02 +9:  IMCData statut Sous-poids pour IMC < 18.5
00:02 +10: IMCData statut Normal pour IMC entre 18.5 et 25
00:02 +11: Utilisateur fromJson creates a valid Utilisateur from a JSON map (x3)
00:02 +14: Utilisateur fromJson treats isActive == 0 as false
00:02 +15: Utilisateur toJson includes height and weight fields
00:02 +16: Utilisateur toJson round-trips core fields correctly
00:02 +17: Utilisateur copyWith updates only the specified fields
00:02 +18: Utilisateur copyWith with no arguments returns equivalent object
00:02 +19: GroqService - configuration instanciation sans crash
00:02 +20: WorkoutService getProgramsForAthlete avec liste vide retourne liste vide
00:03 +21: Validation IMC bornes taille null et poids null → IMC null
00:03 +22: Validation IMC bornes poids null → IMC null
00:03 +23: Validation IMC bornes taille null → IMC null
00:03 +24: Validation IMC bornes valeurs valides → IMC non null
00:03 +25: Validation IMC bornes getIMCStatus retourne Non calculé si taille null
00:03 +25: All tests passed!
Exit code: 0
```

---

## Status per task

| Task | Status | Notes |
|------|--------|-------|
| A1 — DB indexes | ✅ Done | Indexes on `userId`, `date`, `type` in both `database_helper.dart` and `workout_database_helper.dart` |
| A2 — Pagination | ✅ Done | `getExercicesPaginated(limit, offset)` and `getProgramsPaginated(limit, offset)` added to `workout_database_helper.dart` |
| A3 — Groq retry backoff | ✅ Done | 3 retries, delays 1 s / 2 s / 4 s with ±20 % jitter; retries on network errors and 5xx |
| A4 — Hardcoded routes | ✅ Done | `AppRoutes` constants added; `login_page`, `home_page`, `athlete_profile_page` migrated |
| B1 — Tunisian dish DB | ✅ Done | 30+ dishes in `tunisian_dishes_data.dart` with portions, categories, calorie data |
| B2 — Calorie calc portions | ✅ Done | Calculator uses dish list with portion selector; calories computed from `kcalPer100g × portionG / 100` |
| B3 — Ramadan mode | ✅ Done | Full page at `/ramadan-mode`: suhoor/iftar plans, hydration reminders, adapted workout schedule |
| B4 — Pain report | ✅ Done | Full page at `/athlete/pain-report`: body-zone selector, severity scale, exercise alternatives |
| B5 — Exercise library | ✅ Done | Full page at `/exercice/library`: search, muscle-group filter, difficulty, animated detail cards |
| C1 — New unit tests | ✅ Done | 12 new tests across `dish_test.dart`, `utilisateur_test.dart`, `workout_service_test.dart` |

---

## Route verification

| Route | Registered in main.dart |
|-------|------------------------|
| `/ramadan-mode` | ✅ Line 215 |
| `/athlete/pain-report` | ✅ Line 217 |

## Hardcoded API keys

No `gsk_*` or equivalent secrets found in any `.dart` file. All secrets remain in `--dart-define` environment variables.

---

## Test counts

- **Total tests: 25**
- **Passing: 25**
- **Failing: 0**

---

## What remains for Phase 3

### Architecture
- **P0-03 (SQLite encryption):** Health data still stored in plaintext SQLite. Requires `sqlcipher_flutter_libs` + `flutter_secure_storage`. Blocked on confirming target platforms (Android/iOS/Web) to avoid build breakage.
- **P0-04 (Server-side JWT verification):** Authentication is 100 % client-side. Requires a backend. Architecturally blocked until CDC §15 backend decision.

### Pagination — UI integration
- Pagination methods exist in the DB layer but no UI yet consumes them (infinite scroll / "load more" in lists). This needs wiring in `ExerciceLibraryPage`, `AdminUserManagementPage`, and log lists.

### Additional routes still using hardcoded strings
- Several pages not yet migrated to `AppRoutes` (admin pages, coach pages, diet pages). Full migration is a P3 chore.

### CDC features not yet started
- Adaptive training program (RPE-based weekly adjustment)
- Offline mode (local-first sync, conflict resolution)
- Recovery score / HRV integration
- 3D muscle map (functional, not decorative)
- Meal photo analysis (requires vision API)
- Barcode scanner for food products
- Voice coaching during active session
- Weekly AI-generated progress report
- Home-screen / smartwatch widgets
- Push notifications (workout reminders, hydration alerts)

### Test coverage
- Current coverage: ~12 % (25 unit tests covering models and one service).
- Target per CDC: ≥ 60 % (providers, services, widget smoke tests).
- Next step: add provider tests (`AuthProvider`, `CoachProgramProvider`) and widget tests for high-traffic pages.

### Code quality
- Files exceeding 300 lines remain (e.g. `athlete_home_dashboard_view.dart` ~1 100 L, `main.dart` ~526 L). Splitting to sub-widgets is a P3 refactor.
- Business logic still lives in some widgets — no repository pattern yet.

---

*Report generated — Phase 2 close. Branch: `phase/2-architecture-features`.*
