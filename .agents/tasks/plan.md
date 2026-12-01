# Implementation Plan — Sport Energy Flutter App

## Context

- **Project**: Flutter app `projetmobile` (Sport Energy)
- **SDK constraint**: `^3.9.2`, Material 3
- **Build command**: `flutter pub get` then `flutter run`
- **Static analysis**: `flutter analyze` (must finish with 0 errors)
- **Key packages already in pubspec.yaml**: `provider ^6.0.5`, `sqflite ^2.3.0`,
  `share_plus ^8.0.0`, `path_provider ^2.1.0`; no new packages needed.
- **Worktree root**: `c:\Users\kossa\OneDrive\Desktop\mobile_application`

---

## Bug Fixes

---

- [x] 1. Fix role values in `app_roles.dart` and add a French display-label map in `register_page.dart`.

      **What**: `kPublicSignupRoles` currently holds French display strings (`'Athlète'`, `'Coach Sportif'`, etc.). Every role check in the codebase (`auth_provider.dart`, `auth_service.dart`, `home_page.dart`, `main.dart`) uses English values (`'Athlete'`, `'Coach'`, `'Nutritionniste'`). Change the list to English internal values and add a display-label map so the registration dropdown still shows French to the user.

      **Exact changes**:

      In `lib/constants/app_roles.dart`, replace the list with:
      ```dart
      const List<String> kPublicSignupRoles = [
        'Athlete',
        'Coach',
        'Nutritionniste',
        'Physiotherapist',
        'Manager',
      ];

      const Map<String, String> kRoleDisplayLabels = {
        'Athlete':        'Athlète',
        'Coach':          'Coach Sportif',
        'Nutritionniste': 'Nutritionniste',
        'Physiotherapist':'Physiothérapeute',
        'Manager':        'Manager / Directeur',
      };
      ```

      In `lib/pages/auth/register_page.dart`, update the `DropdownButtonFormField` items so each `DropdownMenuItem` displays `kRoleDisplayLabels[role] ?? role` as the child `Text` while keeping `value: role` (the English internal value). No other file needs changing for this bug — `auth_service.dart` already uses `'Athlete'`, `'Coach'`, `'Nutritionniste'`; `auth_provider.dart` defaults to `'Athlete'`; `home_page.dart` and `main.dart` use `.toLowerCase().contains('athlete')` / `.contains('coach')`.

      **Files**: `lib/constants/app_roles.dart`, `lib/pages/auth/register_page.dart`

      **Verify**: `cd c:\Users\kossa\OneDrive\Desktop\mobile_application ; flutter analyze` — no errors introduced. Register as "Athlète" (dropdown label) and confirm the stored role value is `'Athlete'` (visible in the welcome logic that routes to `AthleteHomeDashboardView`).

---

- [x] 2. Register the `/performance/statistiques` route in `main.dart`.

      **What**: `athlete_home_dashboard_view.dart` (line ~300) and `athlete_profile_page.dart` both call `Navigator.pushNamed(context, '/performance/statistiques')`. This route is not registered in `main.dart`, so it crashes at runtime. `ProgressChartsPage` already exists at `lib/pages/progress/progress_charts_page.dart` and is already imported in `main.dart`. Simply add the route entry.

      **Exact change** — inside the `routes` map in `main.dart`, after the existing `'/progress-charts'` entry, add:
      ```dart
      '/performance/statistiques': (context) => const ProgressChartsPage(),
      ```

      **Files**: `lib/main.dart`

      **Verify**: `flutter analyze` — 0 errors. Navigate as an athlete to "Mes Statistiques" — `ProgressChartsPage` renders without a "route not found" error.

---

- [x] 3. Implement `ForgotPasswordPage` and wire the login button to it.

      **What**: `lib/pages/auth/forgot-passwor.dart` is empty. Create a complete `ForgotPasswordPage` widget matching the visual style of `login_page.dart` (gradient background, animated floating circles, white card container). Then fix the `onPressed: () {}` empty callback in `login_page.dart`, add the route to `main.dart`.

      **Exact steps**:

      3a. Create `lib/pages/auth/forgot-passwor.dart` with a `ForgotPasswordPage` `StatefulWidget` that contains:
        - The same `TickerProviderStateMixin` / `AnimationController` / `AnimatedBuilder` floating-circle background as `login_page.dart`
        - A white card container with:
          - Title: `'Mot de passe oublié'`
          - Subtitle: `'Entrez votre email pour recevoir un lien de réinitialisation'`
          - `AuthTextField` for email (import `../../widgets/auth/auth_text_field.dart`)
          - Full-width `ElevatedButton` labelled `'Envoyer'` that shows a `SnackBar` with message `'Un email de réinitialisation a été envoyé'` on press
          - `TextButton` labelled `'Retour à la connexion'` that calls `Navigator.pop(context)`
        - Use `import '../../widgets/auth/auth_text_field.dart'` and no new packages.

      3b. In `lib/pages/auth/login_page.dart`, replace the empty `onPressed`:
      ```dart
      onPressed: () {
        // Navigate to forgot password
      },
      ```
      with:
      ```dart
      onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
      ```

      3c. In `lib/main.dart`, add the import at the top:
      ```dart
      import 'pages/auth/forgot-passwor.dart';
      ```
      And add the route in the `routes` map:
      ```dart
      '/forgot-password': (context) => const ForgotPasswordPage(),
      ```

      **Files**: `lib/pages/auth/forgot-passwor.dart` (create), `lib/pages/auth/login_page.dart`, `lib/main.dart`

      **Verify**: `flutter analyze` — 0 errors. Tap "Mot de passe oublié ?" on the login screen — the forgot-password page opens. Entering an email and pressing "Envoyer" shows the snackbar. "Retour à la connexion" navigates back.

---

- [x] 4. Fix `refreshUser()` to reload from the database, and add `updateCurrentUser()` to `auth_service.dart`.

      **What**: `auth_provider.dart`'s `refreshUser()` currently does `_user = _authService.currentUser`, which just re-reads the in-memory singleton — it never re-queries SQLite. After an IMC update, the profile display never refreshes. Fix it to call the database.

      **Exact changes**:

      In `lib/services/auth_service.dart`, add this method after `logout()`:
      ```dart
      void updateCurrentUser(Utilisateur user) {
        _currentUser = user;
      }
      ```

      In `lib/providers/auth_provider.dart`, replace the `refreshUser()` body:
      ```dart
      Future<void> refreshUser() async {
        try {
          if (_user == null) return;
          final updated = await DatabaseHelper().getUserByEmail(_user!.email);
          if (updated != null) {
            _user = updated;
            _authService.updateCurrentUser(updated);
          }
          notifyListeners();
        } catch (e) {
          _errorMessage = e.toString();
          notifyListeners();
        }
      }
      ```
      Add the missing import at the top of `auth_provider.dart`:
      ```dart
      import '../services/database_helper.dart';
      ```

      **Files**: `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`

      **Verify**: `flutter analyze` — 0 errors. After saving IMC data in `AthleteProfilePage`, the profile view refreshes with the new height/weight without requiring logout/login.

---

- [x] 5. Fix logout in `athlete_profile_page.dart` and `profile_page.dart` to call `auth.logout()`.

      **What**: Both pages navigate to `/login` on logout but never call `Provider.of<AuthProvider>(context, listen: false).logout()`. This means `AuthService._token` and `AuthService._currentUser` remain set, so `isAuthenticated` returns `true` and the app immediately redirects back to home after login navigation.

      **Exact changes**:

      In `lib/pages/profile/athlete_profile_page.dart`, replace the `_logout` method:
      ```dart
      void _logout(BuildContext context) {
        Provider.of<AuthProvider>(context, listen: false).logout();
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      }
      ```

      In `lib/pages/profile/profile_page.dart`, replace the `_logout` method:
      ```dart
      void _logout(BuildContext context) {
        Provider.of<AuthProvider>(context, listen: false).logout();
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      }
      ```

      **Files**: `lib/pages/profile/athlete_profile_page.dart`, `lib/pages/profile/profile_page.dart`

      **Verify**: `flutter analyze` — 0 errors. Tapping "Déconnexion" and confirming clears the session; re-opening the app goes to `LoginPage` instead of directly to `MainNavigation`.

---

- [x] 6. Register the `/admin/programs` route in `main.dart`.

      **What**: `AppRoutes.adminProgramManagement = '/admin/programs'` is defined in `app_routes.dart`. `AdminProgramManagementPage` is already imported in `main.dart` (line ~18: `import 'pages/admin/admin_program_management_page.dart'`). The route is simply never registered in the `routes` map.

      **Exact change** — inside the `routes` map in `main.dart`, after `'/admin/settings'`:
      ```dart
      '/admin/programs': (context) => const AdminProgramManagementPage(),
      ```

      **Files**: `lib/main.dart`

      **Verify**: `flutter analyze` — 0 errors. Navigating to `AppRoutes.adminProgramManagement` from admin UI does not throw a "route not found" error.

---

## Features to Add

---

- [x] 7. Create `WorkoutSummaryPage` and register its route.

      **What**: `AppRoutes.workoutSummary = '/athlete/workout_summary'` exists in `app_routes.dart` but no page file exists. This page is a post-workout summary screen for athletes.

      **Exact steps**:

      7a. Create `lib/pages/athlete/workout_summary_page.dart` as a `StatelessWidget` named `WorkoutSummaryPage`. The page receives no required arguments (it displays a static/mock summary to match the existing pattern of placeholder pages in this codebase):
        - `AppBar` with title `'Résumé d\'entraînement'`, green background `Color(0xFF2E7D32)`
        - A scrollable body with a green gradient summary card showing:
          - Duration: `'45 min'`
          - Exercises: `'12 exercices'`
          - Calories estimate: `'320 kcal'`
          - Each shown with an icon, label, and bold value (match the card style of `athlete_home_dashboard_view.dart`)
        - A `Share` button using `Share.share()` from `share_plus` (already in `pubspec.yaml`) with the text `'J\'ai terminé mon entraînement ! 45 min, 12 exercices, 320 kcal brûlées 💪 #SportEnergy'`
        - A full-width `ElevatedButton` labelled `'Retour au Dashboard'` that calls `Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false)`
        - Import: `import 'package:share_plus/share_plus.dart';`

      7b. In `lib/main.dart`, add the import:
      ```dart
      import 'pages/athlete/workout_summary_page.dart';
      ```
      And add the route in the `routes` map:
      ```dart
      '/athlete/workout_summary': (context) => const WorkoutSummaryPage(),
      ```

      **Files**: `lib/pages/athlete/workout_summary_page.dart` (create), `lib/main.dart`

      **Verify**: `flutter analyze` — 0 errors. `Navigator.pushNamed(context, '/athlete/workout_summary')` renders `WorkoutSummaryPage`. The Share button invokes the share sheet. The dashboard button returns to home.

---

- [x] 8. Fix logout in `profile_page.dart` to properly call `auth.logout()` (covered in item 5 above — this item confirms `profile_page.dart` is complete as a profile page and needs no further structural changes).

      **What**: `profile_page.dart` already has: profile header with name/email/stats, stat cards, quick links, social buttons, and a Logout button. The only missing piece is the `auth.logout()` call, which item 5 fixes. No additional structural work is needed.

      **Confirm**: After item 5 is applied, `profile_page.dart` shows user info (name, email, `Membre depuis ${user.createdAt.year}`), role-conditional buttons (coach workout management, athlete workout view), and a working logout. This satisfies the Feature 2 requirement.

      **Files**: none additional (covered by item 5)

      **Verify**: Same as item 5 — `flutter analyze` passes; logout clears auth state.

---

## Final Verification

---

- [x] 9. Run `flutter analyze` and fix any remaining errors.

      **What**: After all items above, run the analyzer across the whole project. Fix any errors reported — common sources are unused imports, missing `const`, type mismatches, or a forgotten `await`. Do not suppress warnings with `// ignore` unless the warning is a known Flutter framework issue (e.g., deprecated `withOpacity` in older widget code that is not being touched).

      **Files**: whichever files the analyzer flags

      **Verify**:
      ```
      cd c:\Users\kossa\OneDrive\Desktop\mobile_application ; flutter analyze
      ```
      Expected output ends with `No issues found!` or `0 errors`. The app must compile with 0 errors before this plan is considered complete.

---

## Dependency Order

Items must be applied in this order because later items build on earlier ones:

1. Item 1 (roles) → item 7 depends on correct role routing
2. Items 2, 6 (route registration) are independent of each other; both depend on item 1 being applied first so the routing logic is consistent
3. Item 3 (forgot password) is independent
4. Item 4 (refreshUser) must be done before testing item 5, because proper logout test flow includes re-login which exercises the full auth cycle
5. Item 5 (logout) depends on item 4 being in place (the import of `DatabaseHelper` added to `auth_provider.dart`)
6. Items 7–8 (feature pages) are independent of each other but depend on items 1–6 (clean auth and routing)
7. Item 9 (final analyze) must be last

## Notes and Assumptions

- **`isNutritionist` check in `main.dart`**: `main.dart` line ~190 checks `user?.role == 'Nutritionniste'`. This French value is kept as-is in `kPublicSignupRoles` and matches the existing check — no change needed here.
- **`isAdmin` check**: Uses `role == 'Administrator' || role == 'Superuser'`. The default admin seed in `database_helper.dart` uses `'Superuser'`. This is consistent; no change needed.
- **`share_plus` API**: Version `^8.0.0` uses `Share.share(text)` (static method). The import `package:share_plus/share_plus.dart` exposes this directly.
- **No new packages**: All functionality uses packages already declared in `pubspec.yaml`. `flutter pub get` is not required unless the developer starts from a clean environment.
- **`forgot-passwor.dart` filename**: The file has a typo in its name. The plan preserves the existing filename to avoid breaking the import already referenced elsewhere; the class inside is named correctly as `ForgotPasswordPage`.
