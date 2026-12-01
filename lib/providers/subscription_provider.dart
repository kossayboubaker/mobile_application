import 'package:material_ui/material_ui.dart';
import '../models/subscription.dart';
import '../services/payment_service.dart';

/// Provider gérant l'état de l'abonnement de l'utilisateur.
class SubscriptionProvider extends ChangeNotifier {
  Subscription? _subscription;
  bool _isLoading = false;
  String? _errorMessage;

  Subscription? get subscription => _subscription;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isPremium => _subscription?.isPremium ?? false;
  bool get isFree => !isPremium;
  SubscriptionPlan get currentPlan =>
      _subscription?.plan ?? SubscriptionPlan.free;

  /// [DEMO] Charge l'abonnement de l'utilisateur.
  /// En production : vérifie via le backend/Supabase.
  Future<void> loadSubscription(String userId) async {
    _setLoading(true);
    try {
      await Future.delayed(const Duration(milliseconds: 200));
      _subscription = Subscription.free(userId);
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Initie l'upgrade Premium via Konnect (Tunisie).
  Future<String?> upgradeWithKonnect({
    required String userId,
    required SubscriptionPlan plan,
  }) async {
    final pricing = SubscriptionPricing.pricing[plan];
    if (pricing == null) return null;

    _setLoading(true);
    try {
      final url = await PaymentService().initKonnectPayment(
        userId: userId,
        plan: plan,
        amountTND: pricing['tnd'] as double,
      );
      return url;
    } catch (e) {
      _errorMessage = 'Erreur lors de l\'initialisation du paiement : $e';
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Initie l'upgrade Premium via Stripe (international).
  Future<String?> upgradeWithStripe({
    required String userId,
    required SubscriptionPlan plan,
  }) async {
    final pricing = SubscriptionPricing.pricing[plan];
    if (pricing == null) return null;

    _setLoading(true);
    try {
      final url = await PaymentService().initStripePayment(
        userId: userId,
        plan: plan,
        amountEUR: pricing['eur'] as double,
      );
      return url;
    } catch (e) {
      _errorMessage = 'Erreur lors de l\'initialisation du paiement : $e';
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Vérifie un paiement et met à jour le plan si succès.
  Future<bool> confirmPayment({
    required String transactionRef,
    required PaymentProvider provider,
    required SubscriptionPlan plan,
    required String userId,
  }) async {
    _setLoading(true);
    try {
      final result = await PaymentService().verifyPayment(
        transactionRef: transactionRef,
        provider: provider,
      );
      if (result.success) {
        _subscription = Subscription(
          id: result.transactionId ?? transactionRef,
          userId: userId,
          plan: plan,
          status: SubscriptionStatus.active,
          startDate: DateTime.now(),
          endDate: DateTime.now().add(const Duration(days: 30)),
          transactionId: result.transactionId,
          provider: provider,
        );
        notifyListeners();
      }
      return result.success;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
