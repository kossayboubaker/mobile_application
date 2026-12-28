import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/sport_energy_colors.dart';

/// Résultat de l'évaluation d'un garde de route.
enum GuardDecision { showChild, redirectLogin, accessDenied }

/// Rôles considérés comme administrateurs (alias acceptés partout,
/// cf. AuthProvider.isAdmin / AuthService.isAdmin).
const Set<String> kAdminRoles = {'Administrator', 'Superuser', 'Admin'};

/// Widget qui protège une route en fonction du rôle de l'utilisateur.
class RouteGuard extends StatefulWidget {
  const RouteGuard({
    super.key,
    required this.child,
    required this.allowedRoles,
  });

  const RouteGuard.admin({super.key, required this.child})
      : allowedRoles = kAdminRoles;

  const RouteGuard.coach({super.key, required this.child})
      : allowedRoles = const {'Administrator', 'Superuser', 'Admin', 'Coach'};

  const RouteGuard.nutritionist({super.key, required this.child})
      : allowedRoles = const {
          'Administrator',
          'Superuser',
          'Admin',
          'Nutritionniste',
        };

  const RouteGuard.doctor({super.key, required this.child})
      : allowedRoles = const {
          'Administrator',
          'Superuser',
          'Admin',
          'Doctor',
        };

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
    if (kAdminRoles.contains(r) || allowedRoles.contains(r)) {
      return GuardDecision.showChild;
    }
    return GuardDecision.accessDenied;
  }

  @override
  State<RouteGuard> createState() => _RouteGuardState();
}

class _RouteGuardState extends State<RouteGuard> {
  bool _redirecting = false;

  void _redirectToLogin() {
    if (_redirecting) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Efface la pile : impossible de revenir en arrière vers la route protégée.
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil('/login', (route) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final decision = RouteGuard.decide(
      isAuthenticated: auth.isAuthenticated,
      role: auth.user?.role,
      allowedRoles: widget.allowedRoles,
    );

    switch (decision) {
      case GuardDecision.showChild:
        return widget.child;
      case GuardDecision.redirectLogin:
        _redirectToLogin();
        return const Scaffold(
          backgroundColor: SportEnergyColors.background,
          body: Center(child: CircularProgressIndicator()),
        );
      case GuardDecision.accessDenied:
        return Scaffold(
          backgroundColor: SportEnergyColors.background,
          appBar: AppBar(title: const Text('Accès refusé')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock,
                    size: 56,
                    color: SportEnergyColors.error,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Vous n'avez pas les droits nécessaires pour accéder à cette page.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: SportEnergyColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/login',
                        (_) => false,
                      );
                    },
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Se connecter'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
