import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../pages/auth/login_page.dart';
import '../theme/sport_energy_colors.dart';

/// Résultat de l'évaluation d'un garde de route.
enum GuardDecision { showChild, redirectLogin, accessDenied }

/// Widget qui protège une route en fonction du rôle de l'utilisateur.
class RouteGuard extends StatelessWidget {
  const RouteGuard({
    super.key,
    required this.child,
    required this.allowedRoles,
  });

  const RouteGuard.admin({super.key, required this.child})
      : allowedRoles = const {'Administrator', 'Superuser'};

  const RouteGuard.coach({super.key, required this.child})
      : allowedRoles = const {'Administrator', 'Superuser', 'Coach'};

  const RouteGuard.nutritionist({super.key, required this.child})
      : allowedRoles = const {'Administrator', 'Superuser', 'Nutritionniste'};

  final Widget child;
  final Set<String> allowedRoles;

  /// Décision pure, testable sans arbre de widgets.
  static GuardDecision decide({
    required bool isAuthenticated,
    required String? role,
    required Set<String> allowedRoles,
  }) {
    if (!isAuthenticated) return GuardDecision.redirectLogin;
    final r = role ?? '';
    final isPrivileged = r == 'Administrator' || r == 'Superuser';
    if (isPrivileged || allowedRoles.contains(r)) {
      return GuardDecision.showChild;
    }
    return GuardDecision.accessDenied;
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final decision = decide(
      isAuthenticated: auth.isAuthenticated,
      role: auth.user?.role,
      allowedRoles: allowedRoles,
    );

    switch (decision) {
      case GuardDecision.showChild:
        return child;
      case GuardDecision.redirectLogin:
        return const LoginPage();
      case GuardDecision.accessDenied:
        return Scaffold(
          backgroundColor: SportEnergyColors.background,
          appBar: AppBar(title: const Text('Accès refusé')),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock, size: 56, color: SportEnergyColors.error),
                const SizedBox(height: 16),
                Text(
                  "Vous n'avez pas les droits nécessaires pour accéder à cette page.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }
}
