import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/subscription_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';

/// Widget qui affiche son enfant uniquement si l'utilisateur est Premium.
/// Sinon, affiche un placeholder avec un bouton 'Passer au Premium'.
class PremiumGuard extends StatelessWidget {
  final Widget child;
  final String featureName;

  const PremiumGuard({
    super.key,
    required this.child,
    required this.featureName,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<SubscriptionProvider>(
      builder: (context, sub, _) {
        if (sub.isPremium) return child;

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFF9800)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock, size: 48, color: Color(0xFFFF9800)),
              const SizedBox(height: 12),
              Text(
                '$featureName est une fonctionnalité Premium',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Passez au plan Premium pour y accéder.',
                textAlign: TextAlign.center,
                style: TextStyle(color: SportEnergyColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.star),
                label: const Text('Découvrir Premium ⭐'),
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.subscription),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF9800),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}