import 'package:flutter/foundation.dart';
import '../models/subscription.dart';

/// Résultat d'une opération de paiement.
class PaymentResult {
  final bool success;
  final String? transactionId;
  final String? errorMessage;
  final PaymentProvider? provider;

  const PaymentResult({
    required this.success,
    this.transactionId,
    this.errorMessage,
    this.provider,
  });

  factory PaymentResult.success(String transactionId, PaymentProvider provider) =>
      PaymentResult(
        success: true,
        transactionId: transactionId,
        provider: provider,
      );

  factory PaymentResult.failure(String message) =>
      PaymentResult(success: false, errorMessage: message);
}

/// Service de paiement abstrait.
///
/// [DEMO] Paiements simulés — intégration réelle disponible après configuration backend.
/// Architecture prévue :
/// 1. Flutter appelle ce service → génère une URL de paiement
/// 2. L'utilisateur est redirigé vers la page de paiement externe
/// 3. Le backend reçoit le webhook de confirmation (signé, idempotent)
/// 4. Le backend met à jour le statut d'abonnement
/// 5. Flutter vérifie le statut via SubscriptionProvider
class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  /// [DEMO] Initie un paiement Konnect (Tunisie).
  /// En production : appel au backend, jamais directement depuis le client.
  Future<String?> initKonnectPayment({
    required String userId,
    required SubscriptionPlan plan,
    required double amountTND,
  }) async {
    debugPrint('[PaymentService] [DEMO] Konnect payment initié pour userId=$userId, plan=${plan.name}, montant=${amountTND}TND');
    await Future.delayed(const Duration(seconds: 1));
    return 'https://payment.konnect.network/pay?ref=DEMO_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// [DEMO] Initie un paiement Stripe (international).
  Future<String?> initStripePayment({
    required String userId,
    required SubscriptionPlan plan,
    required double amountEUR,
  }) async {
    debugPrint('[PaymentService] [DEMO] Stripe payment initié pour userId=$userId, plan=${plan.name}, montant=${amountEUR}EUR');
    await Future.delayed(const Duration(seconds: 1));
    return 'https://checkout.stripe.com/pay/DEMO_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// [DEMO] Vérifie le statut d'un paiement.
  Future<PaymentResult> verifyPayment({
    required String transactionRef,
    required PaymentProvider provider,
  }) async {
    debugPrint('[PaymentService] [DEMO] Vérification paiement : $transactionRef ($provider)');
    await Future.delayed(const Duration(milliseconds: 500));
    return PaymentResult.success(transactionRef, provider);
  }

  /// [DEMO] Restaure les abonnements (App Store / Google Play).
  Future<bool> restorePurchases(String userId) async {
    debugPrint('[PaymentService] [DEMO] Restauration des achats pour $userId');
    return false;
  }
}
