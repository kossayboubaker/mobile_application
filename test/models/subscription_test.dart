import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/subscription.dart';
import 'package:projetmobile/services/payment_service.dart';

void main() {
  group('Subscription', () {
    test('free() retourne un abonnement gratuit actif', () {
      final sub = Subscription.free('user-1');
      expect(sub.plan, SubscriptionPlan.free);
      expect(sub.isActive, true);
      expect(sub.isPremium, false);
    });

    test('isPremium false pour le plan gratuit', () {
      final sub = Subscription(
        id: 'id',
        userId: 'user-1',
        plan: SubscriptionPlan.free,
        status: SubscriptionStatus.active,
        startDate: DateTime.now(),
      );
      expect(sub.isPremium, false);
    });

    test('isPremium true pour le plan premium actif', () {
      final sub = Subscription(
        id: 'id',
        userId: 'user-1',
        plan: SubscriptionPlan.premium,
        status: SubscriptionStatus.active,
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 30)),
      );
      expect(sub.isPremium, true);
    });

    test('isPremium false pour premium expiré', () {
      final sub = Subscription(
        id: 'id',
        userId: 'user-1',
        plan: SubscriptionPlan.premium,
        status: SubscriptionStatus.active,
        startDate: DateTime.now().subtract(const Duration(days: 60)),
        endDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(sub.isPremium, false);
    });

    test('toJson / fromJson round-trip', () {
      final sub = Subscription(
        id: 'test-id',
        userId: 'user-1',
        plan: SubscriptionPlan.premium,
        status: SubscriptionStatus.active,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        transactionId: 'txn-123',
        provider: PaymentProvider.konnect,
      );
      final json = sub.toJson();
      final restored = Subscription.fromJson(json);
      expect(restored.id, sub.id);
      expect(restored.plan, sub.plan);
      expect(restored.provider, sub.provider);
    });

    test('SubscriptionPricing contient des tarifs pour tous les plans', () {
      for (final plan in SubscriptionPlan.values) {
        final pricing = SubscriptionPricing.pricing[plan];
        expect(pricing, isNotNull, reason: '$plan manque dans pricing');
        expect(pricing!['tnd'], isA<double>());
        expect(pricing['eur'], isA<double>());
      }
    });
  });

  group('PaymentResult', () {
    test('success() crée un résultat succès', () {
      final result = PaymentResult.success('txn-456', PaymentProvider.stripe);
      expect(result.success, true);
      expect(result.transactionId, 'txn-456');
    });

    test('failure() crée un résultat échec', () {
      final result = PaymentResult.failure('Carte refusée');
      expect(result.success, false);
      expect(result.errorMessage, 'Carte refusée');
    });
  });
}
