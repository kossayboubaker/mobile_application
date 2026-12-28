import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/subscription_provider.dart';
import '../models/subscription.dart';
import '../theme/sport_energy_colors.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  void _showPaymentDialog(SubscriptionPlan selectedPlan) {
    final userId = context.read<AuthProvider>().user?.idUtilisateur;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connectez-vous avant de choisir un plan.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Méthode de paiement'),
        content: const Text('Choisissez votre méthode de paiement sécurisé.'),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<SubscriptionProvider>().upgradeWithKonnect(
                userId: userId,
                plan: selectedPlan,
              );
              if (mounted) {
                _showSuccessDialog(selectedPlan, PaymentProvider.konnect, userId);
              }
            },
            child: const Text('🇹🇳 Konnect (TND)'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<SubscriptionProvider>().upgradeWithStripe(
                userId: userId,
                plan: selectedPlan,
              );
              if (mounted) {
                _showSuccessDialog(selectedPlan, PaymentProvider.stripe, userId);
              }
            },
            child: const Text('🌍 Stripe (EUR)'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(
    SubscriptionPlan plan,
    PaymentProvider provider,
    String userId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Paiement simulé ✅'),
        content: const Text(
          'Redirection vers la page de paiement simulée. En production, vous seriez redirigé vers le vrai terminal de paiement.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<SubscriptionProvider>().confirmPayment(
                transactionRef:
                    'DEMO_${DateTime.now().millisecondsSinceEpoch}',
                provider: provider,
                plan: plan,
                userId: userId,
              );
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(
    BuildContext context,
    SubscriptionPlan plan,
    Map<String, dynamic> pricing,
    SubscriptionPlan currentPlan,
  ) {
    final isPremiumPlan = plan == SubscriptionPlan.premium;
    final isCurrentPlan = plan == currentPlan;
    final features = pricing['features'] as List<dynamic>;
    final tnd = pricing['tnd'] as double;
    final eur = pricing['eur'] as double;
    final label = pricing['label'] as String;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isCurrentPlan
            ? const BorderSide(color: SportEnergyColors.lime, width: 2)
            : BorderSide.none,
      ),
      elevation: isPremiumPlan ? 4 : 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isPremiumPlan)
                  Chip(
                    label: const Text(
                      'Populaire ⭐',
                      style: TextStyle(
                        color: SportEnergyColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: const Color(0xFFFF9800),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            // Price row
            Text(
              plan == SubscriptionPlan.free
                  ? 'Gratuit'
                  : '${tnd.toStringAsFixed(1)} TND / mois',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: SportEnergyColors.lime,
              ),
            ),
            if (plan != SubscriptionPlan.free) ...[
              Text(
                '${eur.toStringAsFixed(2)} €/mois',
                style: TextStyle(
                  fontSize: 13,
                  color: SportEnergyColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            // Features list
            ...features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: SportEnergyColors.lime,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature as String,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // CTA button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isCurrentPlan
                    ? null
                    : () => _showPaymentDialog(plan),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCurrentPlan
                      ? SportEnergyColors.textSecondary
                      : SportEnergyColors.lime,
                  foregroundColor:
                      isCurrentPlan ? SportEnergyColors.textSecondary : SportEnergyColors.textPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  isCurrentPlan ? 'Plan actuel' : 'Choisir ce plan',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sport Energy Premium ⭐'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1 — Simulation notice (dark contrast)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SportEnergyColors.warning.withValues(alpha: 0.12),
                border: Border.all(
                  color: SportEnergyColors.warning.withValues(alpha: 0.45),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: SportEnergyColors.warning,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '[DEMO] Paiements en mode simulation — Intégration réelle disponible après configuration backend',
                      style: TextStyle(
                        fontSize: 12,
                        color: SportEnergyColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section 2 — Current plan card
            Consumer<SubscriptionProvider>(
              builder: (context, subscriptionProvider, _) {
                final planLabel = SubscriptionPricing
                        .pricing[subscriptionProvider.currentPlan]?['label']
                    as String? ??
                    'Gratuit';
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(
                      color: SportEnergyColors.lime,
                      width: 3,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      border: const Border(
                        left: BorderSide(
                          color: SportEnergyColors.lime,
                          width: 5,
                        ),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified,
                          color: SportEnergyColors.lime,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Votre plan actuel : $planLabel',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Section 3 — Plan cards
            const Text(
              'Choisissez votre plan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Consumer<SubscriptionProvider>(
              builder: (context, subscriptionProvider, _) {
                final currentPlan = subscriptionProvider.currentPlan;
                return Column(
                  children: SubscriptionPlan.values.map((plan) {
                    final pricing = SubscriptionPricing.pricing[plan]!;
                    return _buildPlanCard(
                      context,
                      plan,
                      pricing,
                      currentPlan,
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}