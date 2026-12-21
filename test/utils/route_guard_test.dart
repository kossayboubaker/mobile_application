import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/utils/route_guard.dart';

void main() {
  const adminRoles = {'Administrator', 'Superuser'};
  const coachRoles = {'Administrator', 'Superuser', 'Coach'};
  const nutritionistRoles = {'Administrator', 'Superuser', 'Nutritionniste'};

  group('RouteGuard.decide', () {
    test('utilisateur non authentifié -> redirectLogin', () {
      final decision = RouteGuard.decide(
        isAuthenticated: false,
        role: null,
        allowedRoles: adminRoles,
      );
      expect(decision, GuardDecision.redirectLogin);
    });

    test("rôle 'Athlete' sur l'ensemble admin -> accessDenied", () {
      final decision = RouteGuard.decide(
        isAuthenticated: true,
        role: 'Athlete',
        allowedRoles: adminRoles,
      );
      expect(decision, GuardDecision.accessDenied);
    });

    test("'Administrator' et 'Superuser' -> showChild sur les trois gardes", () {
      for (final role in ['Administrator', 'Superuser']) {
        for (final roles in [adminRoles, coachRoles, nutritionistRoles]) {
          expect(
            RouteGuard.decide(
              isAuthenticated: true,
              role: role,
              allowedRoles: roles,
            ),
            GuardDecision.showChild,
          );
        }
      }
    });

    test("alias 'Admin' accepté partout, comme AuthProvider.isAdmin", () {
      for (final roles in [adminRoles, coachRoles, nutritionistRoles]) {
        expect(
          RouteGuard.decide(
            isAuthenticated: true,
            role: 'Admin',
            allowedRoles: roles,
          ),
          GuardDecision.showChild,
        );
      }
    });

    test("'Coach' sur l'ensemble coach -> showChild", () {
      expect(
        RouteGuard.decide(
          isAuthenticated: true,
          role: 'Coach',
          allowedRoles: coachRoles,
        ),
        GuardDecision.showChild,
      );
    });

    test("'Nutritionniste' sur l'ensemble nutritionniste -> showChild", () {
      expect(
        RouteGuard.decide(
          isAuthenticated: true,
          role: 'Nutritionniste',
          allowedRoles: nutritionistRoles,
        ),
        GuardDecision.showChild,
      );
    });

    test("'Coach' sur l'ensemble admin -> accessDenied", () {
      expect(
        RouteGuard.decide(
          isAuthenticated: true,
          role: 'Coach',
          allowedRoles: adminRoles,
        ),
        GuardDecision.accessDenied,
      );
    });
  });
}
